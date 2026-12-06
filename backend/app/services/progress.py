"""Procesar eventos y recalcular el progreso (ADR-0022). Une validación, reglas y almacén."""

from __future__ import annotations

import time
from collections.abc import Callable
from dataclasses import dataclass
from datetime import datetime
from typing import Any, Protocol

from app.errors import ApiError
from app.services import points_engine as engine
from app.services.event_ids import check_event_id, server_event_id

#: Tipos cuyo `refId` es una lección (o, en `question_answered`, una de sus preguntas).
LESSON_TYPES = frozenset({"lesson_completed", "quiz_completed", "question_answered"})


class RulesUnavailable(Exception):
    """Falta `config/gamification` o no se puede leer."""


@dataclass(frozen=True)
class Commit:
    """Lo que el almacén escribe junto: el estado, el resumen y los eventos nuevos."""

    state: engine.State
    summary: dict[str, Any]
    events: list[engine.RecordedEvent]
    outcome: engine.Outcome | None = None


class ProgressStore(Protocol):
    """Acceso a Firestore (o a un doble en las pruebas)."""

    def read_rules(self) -> dict[str, Any] | None: ...

    def activity_enabled(self, activity_id: str) -> bool | None:
        """`True` o `False` según `enabled`; `None` si la actividad no existe."""
        ...

    def lesson_catalog(self) -> dict[str, dict[str, int]]:
        """`{lessonId: {questionId: número de opciones}}` de `lessons/` y sus `questions`."""
        ...

    def submit(
        self,
        uid: str,
        event_id: str,
        decide: Callable[[engine.State], Commit],
        *,
        event_fields: dict[str, Any],
    ) -> Commit | None:
        """En una transacción: si `progress_events/{event_id}` ya existe, no escribe nada y
        devuelve `None`; si no, llama a `decide(estado)` y escribe el evento, los
        derivados y `progress/{uid}`. `decide` puede correr más de una vez si la
        transacción se reintenta: no tiene efectos propios."""
        ...

    def read_state(self, uid: str) -> engine.State: ...

    def save_summary(self, uid: str, decide: Callable[[engine.State], Commit]) -> Commit: ...


@dataclass(frozen=True)
class EventResult:
    status: str
    points_awarded: int
    total_points: int
    level: int
    new_badges: list[str]
    completed_missions: list[str]


class ProgressService:
    def __init__(
        self,
        store: ProgressStore,
        *,
        rules_ttl_seconds: float = 300,
        monotonic: Callable[[], float] = time.monotonic,
    ) -> None:
        self._store = store
        self._rules_ttl = rules_ttl_seconds
        self._monotonic = monotonic
        self._rules: engine.Rules | None = None
        self._rules_at = 0.0

    def rules(self) -> engine.Rules:
        """Reglas de `config/gamification`, con caché. Se leen fuera de la transacción."""
        if self._rules is not None and self._monotonic() - self._rules_at < self._rules_ttl:
            return self._rules
        data = self._store.read_rules()
        if not data:
            raise RulesUnavailable("Falta config/gamification")
        try:
            rules = engine.Rules.from_json(data)
        except (KeyError, TypeError, ValueError) as error:
            raise RulesUnavailable(f"config/gamification no se puede leer: {error}") from error
        self._rules, self._rules_at = rules, self._monotonic()
        return rules

    def submit(
        self,
        *,
        uid: str,
        event_id: str,
        event_type: str,
        ref_id: str,
        payload: dict[str, Any],
        client_created_at: datetime | None,
        now: datetime,
    ) -> EventResult:
        problem = check_event_id(uid=uid, event_type=event_type, ref_id=ref_id, event_id=event_id, now=now)
        if problem:
            raise ApiError(422, "invalid_event", problem)
        if event_type == "game_completed":
            enabled = self._store.activity_enabled(ref_id)
            if enabled is None:
                raise ApiError(422, "unknown_activity", f"La actividad {ref_id} no existe")
            if not enabled:
                raise ApiError(422, "activity_disabled", f"La actividad {ref_id} está deshabilitada")
        if event_type in LESSON_TYPES:
            payload = self._check_lesson_event(event_type, ref_id, payload)
        if event_type == "content_viewed":
            expected = self.rules().content_rewards.get(ref_id)
            if expected is None or payload.get("contentType") != expected:
                raise ApiError(
                    422, "unknown_content", f"{ref_id} no es contenido que dé Gotas XP o su contentType no coincide"
                )
        return self._process(
            uid=uid,
            event_id=event_id,
            event_type=event_type,
            ref_id=ref_id,
            event_fields={
                "uid": uid,
                "payload": payload,
                "clientCreatedAt": client_created_at.isoformat() if client_created_at else None,
            },
            now=now,
        )

    def _check_lesson_event(self, event_type: str, ref_id: str, payload: dict[str, Any]) -> dict[str, Any]:
        """La lección o la pregunta existen en Firestore y las respuestas son de esa lección
        (API_CONTRACTS §3.4). Devuelve el payload que se guarda: solo los campos validados,
        así que un `score` u otra clave que mande el cliente no llega a `progress_events`.
        Las reglas dan puntos fijos por tipo: el puntaje de la trivia todavía no se calcula,
        pero sus respuestas ya tienen que poder calcularse."""
        catalog = self._store.lesson_catalog()
        if event_type == "question_answered":
            options = next((questions[ref_id] for questions in catalog.values() if ref_id in questions), None)
            if options is None:
                raise ApiError(422, "unknown_question", f"La pregunta {ref_id} no existe")
            selected = payload.get("selectedIndex")
            if not _valid_index(selected, options):
                raise ApiError(422, "invalid_payload", "selectedIndex no es una opción de la pregunta")
            return {"selectedIndex": selected}
        questions = catalog.get(ref_id)
        if questions is None:
            raise ApiError(422, "unknown_lesson", f"La lección {ref_id} no existe")
        if event_type == "lesson_completed":
            return {}
        problem = _check_answers(payload.get("answers"), questions)
        if problem:
            raise ApiError(422, "invalid_payload", problem)
        return {
            "answers": [
                {"questionId": answer["questionId"], "selectedIndex": answer["selectedIndex"]}
                for answer in payload["answers"]
            ]
        }

    def record_server_event(self, *, uid: str, event_type: str, ref_id: str, now: datetime) -> EventResult:
        """Registra un evento que emite el backend, no la app (`SERVER_TYPES`, ADR-0030).

        Mismo motor e idempotencia que `submit`: el ID es determinista y el evento se crea
        una sola vez, así que llamarlo de nuevo devuelve `duplicate` y no suma.
        """
        event_id = server_event_id(uid=uid, event_type=event_type, ref_id=ref_id)
        return self._process(
            uid=uid,
            event_id=event_id,
            event_type=event_type,
            ref_id=ref_id,
            event_fields={"uid": uid, "payload": {}, "clientCreatedAt": None, "source": "server"},
            now=now,
        )

    def _process(
        self,
        *,
        uid: str,
        event_id: str,
        event_type: str,
        ref_id: str,
        event_fields: dict[str, Any],
        now: datetime,
    ) -> EventResult:
        rules = self.rules()

        def decide(state: engine.State) -> Commit:
            outcome = engine.apply(
                state, rules, uid=uid, event_id=event_id, event_type=event_type, ref_id=ref_id, now=now
            )
            return Commit(outcome.state, engine.snapshot(outcome.state, rules, now), outcome.events, outcome)

        commit = self._store.submit(uid, event_id, decide, event_fields=event_fields)
        if commit is None or commit.outcome is None:
            # Ya se había procesado: no puntúa otra vez (idempotencia).
            summary = engine.snapshot(self._store.read_state(uid), rules, now)
            return EventResult("duplicate", 0, summary["totalPoints"], summary["level"]["number"], [], [])
        outcome = commit.outcome
        return EventResult(
            "processed",
            outcome.points_awarded,
            outcome.total_points,
            outcome.level,
            outcome.new_badge_ids,
            outcome.completed_mission_ids,
        )

    def refresh(self, *, uid: str, now: datetime) -> dict[str, Any]:
        """Recalcula `progress/{uid}` con la hora actual: las misiones cambian de ventana."""
        rules = self.rules()
        commit = self._store.save_summary(uid, lambda state: Commit(state, engine.snapshot(state, rules, now), []))
        return commit.summary


def _valid_index(value: Any, options: int) -> bool:
    return isinstance(value, int) and not isinstance(value, bool) and 0 <= value < options


def _check_answers(answers: Any, questions: dict[str, int]) -> str | None:
    """Por qué las respuestas de `quiz_completed` no valen, o `None` si valen."""
    if not isinstance(answers, list) or not answers:
        return "quiz_completed lleva answers: [{questionId, selectedIndex}, ...]"
    seen: set[str] = set()
    for answer in answers:
        question_id = answer.get("questionId") if isinstance(answer, dict) else None
        if not isinstance(question_id, str) or question_id not in questions:
            return f"{question_id!r} no es una pregunta de esta lección"
        if question_id in seen:
            return f"{question_id} está respondida dos veces"
        seen.add(question_id)
        if not _valid_index(answer.get("selectedIndex"), questions[question_id]):
            return f"selectedIndex de {question_id} no es una opción de la pregunta"
    return None
