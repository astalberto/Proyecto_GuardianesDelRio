"""Dobles de prueba compartidos por las pruebas del backend."""

from __future__ import annotations

import copy
import json
from collections.abc import Callable
from pathlib import Path
from typing import Any

from app.services import points_engine as engine
from app.services.progress import Commit

REPO = Path(__file__).resolve().parents[2]
CASES_FILE = REPO / "firebase" / "seeds" / "app" / "progress_cases.json"


def golden_cases() -> dict[str, Any]:
    """`progress_cases.json`: las reglas de prueba y los casos que comparten app y backend."""
    return json.loads(CASES_FILE.read_text(encoding="utf-8"))


def answers(lesson_id: str) -> dict[str, Any]:
    """Payload de `quiz_completed` que responde la primera opción de cada pregunta de una
    lección de `progress_cases.json` (`lessons`)."""
    questions = golden_cases()["lessons"][lesson_id]
    return {"answers": [{"questionId": question, "selectedIndex": 0} for question in questions]}


class MemoryProgressStore:
    """`ProgressStore` en memoria con la misma regla que Firestore: un evento se crea una sola vez.

    `decide_runs` cuenta las veces que corrió `decide`; `retries` la hace correr de más,
    como cuando Firestore reintenta una transacción. Las lecciones son las de
    `progress_cases.json` salvo que se pasen otras.
    """

    def __init__(
        self,
        rules: dict[str, Any] | None,
        *,
        activities: set[str] | None = None,
        disabled: set[str] | None = None,
        lessons: dict[str, dict[str, int]] | None = None,
        retries: int = 0,
    ) -> None:
        self.rules = rules
        self.activities = activities or set()
        self.disabled = disabled or set()
        self.lessons = golden_cases()["lessons"] if lessons is None else lessons
        self.retries = retries
        self.events: dict[str, dict[str, Any]] = {}
        self.progress: dict[str, dict[str, Any]] = {}
        self.decide_runs = 0

    def read_rules(self) -> dict[str, Any] | None:
        return copy.deepcopy(self.rules)

    def activity_enabled(self, activity_id: str) -> bool | None:
        if activity_id not in self.activities:
            return None
        return activity_id not in self.disabled

    def lesson_catalog(self) -> dict[str, dict[str, int]]:
        return copy.deepcopy(self.lessons)

    def read_state(self, uid: str) -> engine.State:
        document = self.progress.get(uid)
        return engine.State.from_json(document["state"] if document else None)

    def submit(
        self,
        uid: str,
        event_id: str,
        decide: Callable[[engine.State], Commit],
        *,
        event_fields: dict[str, Any],
    ) -> Commit | None:
        if event_id in self.events:
            return None
        commit = self._decide(uid, decide)
        for recorded in commit.events:
            if recorded.id in self.events:
                raise AssertionError(f"{recorded.id} ya existía: create-only")
            data = {"uid": uid, "type": recorded.type, "refId": recorded.ref_id, "day": recorded.day, "points": recorded.points}
            if recorded.id == event_id:
                data.update(event_fields)
            self.events[recorded.id] = data
        self._save(uid, commit)
        return commit

    def save_summary(self, uid: str, decide: Callable[[engine.State], Commit]) -> Commit:
        commit = self._decide(uid, decide)
        self._save(uid, commit)
        return commit

    def _decide(self, uid: str, decide: Callable[[engine.State], Commit]) -> Commit:
        # Cada intento lee el estado guardado, como una transacción que vuelve a empezar.
        for _ in range(self.retries):
            self.decide_runs += 1
            decide(self.read_state(uid))
        self.decide_runs += 1
        return decide(self.read_state(uid))

    def _save(self, uid: str, commit: Commit) -> None:
        # JSON de ida y vuelta: lo guardado no comparte objetos con el motor, como en Firestore.
        self.progress[uid] = json.loads(json.dumps({"state": commit.state.to_json(), **commit.summary}))


class MemoryAccountStore:
    """`AccountStore` en memoria: las colecciones que toca una cuenta, como `id -> documento`."""

    def __init__(self) -> None:
        self.users: dict[str, dict[str, Any]] = {}
        self.progress: dict[str, dict[str, Any]] = {}
        self.events: dict[str, dict[str, Any]] = {}
        self.reports: dict[str, dict[str, Any]] = {}

    def create_once(self, uid: str, data: dict[str, Any]) -> dict[str, Any] | None:
        if uid in self.users:
            return dict(self.users[uid])
        self.users[uid] = dict(data)
        return None

    def update_alias(self, uid: str, alias: str) -> dict[str, Any] | None:
        if uid not in self.users:
            return None
        self.users[uid]["alias"] = alias
        return dict(self.users[uid])

    def copy_role(self, uid: str, role: str) -> None:
        if uid in self.users:
            self.users[uid]["role"] = role

    def delete_all(self, uid: str) -> None:
        self.users.pop(uid, None)
        self.progress.pop(uid, None)
        for collection in (self.events, self.reports):
            for key in [key for key, doc in collection.items() if doc["uid"] == uid]:
                del collection[key]

    def list_profiles(self, *, max_docs: int) -> list[tuple[str, dict[str, Any]]]:
        return [(uid, dict(doc)) for uid, doc in self.users.items()][:max_docs]


class MemoryAccountAuth:
    """`AccountAuth` en memoria: las cuentas de Auth que existen y sus roles."""

    def __init__(self, uids: set[str]) -> None:
        self.uids = uids
        self.roles: dict[str, str] = {}
        self.calls: list[str] = []

    def delete_user(self, uid: str) -> None:
        self.calls.append(f"delete:{uid}")
        self.uids.discard(uid)

    def exists(self, uid: str) -> bool:
        return uid in self.uids

    def set_role(self, uid: str, role: str) -> bool:
        if uid not in self.uids:
            return False
        self.roles[uid] = role
        return True
