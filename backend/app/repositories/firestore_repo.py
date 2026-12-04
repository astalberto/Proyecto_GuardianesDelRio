"""Progreso en Firestore con el Admin SDK (ADR-0022).

Las reglas de Firestore no aplican al Admin SDK: solo el backend escribe
`progress/{uid}` y `progress_events`.
"""

from __future__ import annotations

import time
from collections.abc import Callable
from typing import Any

from google.cloud import firestore

from app.services import points_engine as engine
from app.services.progress import Commit


class FirestoreProgressStore:
    def __init__(self, client: firestore.Client, *, games_ttl_seconds: float = 300) -> None:
        self._db = client
        self._games_ttl = games_ttl_seconds
        self._games: dict[str, tuple[float, dict[str, bool]]] = {}

    def read_rules(self) -> dict[str, Any] | None:
        snapshot = self._db.document("config/gamification").get()
        return snapshot.to_dict() if snapshot.exists else None

    def activity_enabled(self, activity_id: str) -> bool | None:
        """`A5-wordsearch` existe si `games/A5` lo trae en `activities`; está habilitada salvo
        `enabled: false`, que pone el admin (ADR-0029). `None` si no existe. Con caché, por la
        cuota: un cambio del admin tarda hasta `games_ttl_seconds` en llegar."""
        game_id = activity_id.split("-", 1)[0]
        cached = self._games.get(game_id)
        if cached is None or time.monotonic() - cached[0] > self._games_ttl:
            snapshot = self._db.document(f"games/{game_id}").get()
            activities = (snapshot.to_dict() or {}).get("activities", []) if snapshot.exists else []
            states = {activity.get("id"): activity.get("enabled", True) is not False for activity in activities}
            cached = (time.monotonic(), states)
            self._games[game_id] = cached
        return cached[1].get(activity_id)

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

        @firestore.transactional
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

        return run(self._db.transaction())

    def save_summary(self, uid: str, decide: Callable[[engine.State], Commit]) -> Commit:
        progress_ref = self._db.document(f"progress/{uid}")

        @firestore.transactional
        def run(transaction: firestore.Transaction) -> Commit:
            commit = decide(_state(progress_ref.get(transaction=transaction)))
            transaction.set(progress_ref, _progress_document(commit))
            return commit

        return run(self._db.transaction())


def _state(snapshot: Any) -> engine.State:
    return engine.State.from_json((snapshot.to_dict() or {}).get("state")) if snapshot.exists else engine.State()


def _progress_document(commit: Commit) -> dict[str, Any]:
    return {"state": commit.state.to_json(), **commit.summary, "computedAt": firestore.SERVER_TIMESTAMP}
