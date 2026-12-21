"""Progreso en Firestore con el Admin SDK (ADR-0022).

Las reglas de Firestore no aplican al Admin SDK: solo el backend escribe
`progress/{uid}` y `progress_events`.
"""

from __future__ import annotations

import random
import time
from collections.abc import Callable
from typing import Any, TypeVar

from google.api_core.exceptions import Aborted
from google.cloud import firestore

from app.services import points_engine as engine
from app.services.progress import Commit

T = TypeVar("T")

#: Veces que se intenta una transacción si otra escribe lo mismo a la vez, y la espera
#: máxima antes del segundo intento, que se duplica en cada uno.
TRANSACTION_ATTEMPTS = 6
TRANSACTION_BACKOFF_SECONDS = 0.1


class FirestoreProgressStore:
    def __init__(
        self,
        client: firestore.Client,
        *,
        games_ttl_seconds: float = 300,
        lessons_ttl_seconds: float = 3600,
        monotonic: Callable[[], float] = time.monotonic,
        sleep: Callable[[float], None] = time.sleep,
    ) -> None:
        self._db = client
        self._games_ttl = games_ttl_seconds
        self._lessons_ttl = lessons_ttl_seconds
        self._monotonic = monotonic
        self._sleep = sleep
        self._games: dict[str, tuple[float, dict[str, bool]]] = {}
        self._lessons: tuple[float, dict[str, dict[str, int]]] | None = None

    def read_rules(self) -> dict[str, Any] | None:
        snapshot = self._db.document("config/gamification").get()
        return snapshot.to_dict() if snapshot.exists else None

    def activity_enabled(self, activity_id: str) -> bool | None:
        """`A5-wordsearch` existe si `games/A5` lo trae en `activities`; está habilitada salvo
        `enabled: false`, que pone el admin (ADR-0029). `None` si no existe. Con caché, por la
        cuota: un cambio del admin tarda hasta `games_ttl_seconds` en llegar."""
        game_id = activity_id.split("-", 1)[0]
        cached = self._games.get(game_id)
        if cached is None or self._monotonic() - cached[0] > self._games_ttl:
            snapshot = self._db.document(f"games/{game_id}").get()
            activities = (snapshot.to_dict() or {}).get("activities", []) if snapshot.exists else []
            states = {activity.get("id"): activity.get("enabled", True) is not False for activity in activities}
            cached = (self._monotonic(), states)
            self._games[game_id] = cached
        return cached[1].get(activity_id)

    def lesson_catalog(self) -> dict[str, dict[str, int]]:
        """Las lecciones de `lessons/` con sus preguntas de `lessons/{id}/questions` (ADR-0019):
        `{lessonId: {questionId: número de opciones}}`. Cuesta una lectura por lección y otra
        por pregunta (hoy 14 y 42), así que se guarda `lessons_ttl_seconds`: las lecciones
        solo cambian con el seed, y lo que edite el admin tarda eso en llegar."""
        if self._lessons is None or self._monotonic() - self._lessons[0] > self._lessons_ttl:
            catalog = {
                lesson.id: {
                    question.id: len((question.to_dict() or {}).get("options") or [])
                    for question in lesson.reference.collection("questions").stream()
                }
                for lesson in self._db.collection("lessons").stream()
            }
            self._lessons = (self._monotonic(), catalog)
        return self._lessons[1]

    def read_state(self, uid: str) -> engine.State:
        snapshot = self._db.document(f"progress/{uid}").get()
        return _state(snapshot)

    def submit(
        self,
        uid: str,
        event_id: str,
        decide: Callable[[engine.State], Commit],
        *,
        event_fields: dict[str, Any],
    ) -> Commit | None:
        progress_ref = self._db.document(f"progress/{uid}")
        event_ref = self._db.document(f"progress_events/{event_id}")

        def run(transaction: firestore.Transaction) -> Commit | None:
            # Todas las lecturas antes de cualquier escritura. Leer progress/{uid}
            # ordena los eventos de un mismo usuario.
            progress = progress_ref.get(transaction=transaction)
            if event_ref.get(transaction=transaction).exists:
                return None
            commit = decide(_state(progress))
            for recorded in commit.events:
                data: dict[str, Any] = {
                    "uid": uid,
                    "type": recorded.type,
                    "refId": recorded.ref_id,
                    "day": recorded.day,
                    "points": recorded.points,
                    "processedAt": firestore.SERVER_TIMESTAMP,
                }
                if recorded.id == event_id:
                    data.update(event_fields)
                # create(): si el documento ya existe, la transacción falla (idempotencia).
                transaction.create(self._db.document(f"progress_events/{recorded.id}"), data)
            transaction.set(progress_ref, _progress_document(commit))
            return commit

        return self._in_transaction(run)

    def save_summary(self, uid: str, decide: Callable[[engine.State], Commit]) -> Commit:
        progress_ref = self._db.document(f"progress/{uid}")

        def run(transaction: firestore.Transaction) -> Commit:
            commit = decide(_state(progress_ref.get(transaction=transaction)))
            transaction.set(progress_ref, _progress_document(commit))
            return commit

        return self._in_transaction(run)

    def _in_transaction(self, run: Callable[[firestore.Transaction], T]) -> T:
        """Corre `run` en una transacción y la repite si chocó con otra de la misma cuenta.

        El SDK repite sin esperar y se rinde a los 5 intentos: con varios eventos a la vez,
        las transacciones vuelven a chocar entre ellas. Con una espera al azar, una termina
        mientras las demás esperan.
        """
        attempt = 1
        while True:
            try:
                return firestore.transactional(run)(self._db.transaction(max_attempts=1))
            except (Aborted, ValueError) as error:
                # Al confirmar, el SDK envuelve el choque en un ValueError; al leer, llega tal cual.
                collided = isinstance(error, Aborted) or isinstance(error.__cause__, Aborted)
                if not collided or attempt == TRANSACTION_ATTEMPTS:
                    raise
            self._sleep(random.uniform(0, TRANSACTION_BACKOFF_SECONDS * 2 ** (attempt - 1)))
            attempt += 1


def _state(snapshot: Any) -> engine.State:
    return engine.State.from_json((snapshot.to_dict() or {}).get("state")) if snapshot.exists else engine.State()


def _progress_document(commit: Commit) -> dict[str, Any]:
    return {"state": commit.state.to_json(), **commit.summary, "computedAt": firestore.SERVER_TIMESTAMP}
