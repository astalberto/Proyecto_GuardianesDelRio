"""`lessons/` y `games/` para el admin, con el Admin SDK (las reglas no dejan escribirlos
desde la app). Los cambios van en transacciones: dos admins a la vez no se pisan."""

from __future__ import annotations

from collections.abc import Callable
from typing import Any

from google.cloud import firestore


class FirestoreContentStore:
    def __init__(self, client: firestore.Client) -> None:
        self._db = client

    def list_lessons(self) -> list[tuple[str, dict[str, Any]]]:
        return [
            (doc.id, doc.to_dict() or {})
            for doc in self._db.collection("lessons").stream()
        ]

    def list_questions(self, lesson_id: str) -> list[tuple[str, dict[str, Any]]]:
        questions = self._db.collection(f"lessons/{lesson_id}/questions")
        return [(doc.id, doc.to_dict() or {}) for doc in questions.stream()]

    def update_question(
        self,
        lesson_id: str,
        question_id: str,
        change: Callable[[dict[str, Any]], dict[str, Any]],
    ) -> dict[str, Any] | None:
        ref = self._db.document(f"lessons/{lesson_id}/questions/{question_id}")

        @firestore.transactional
        def run(transaction: firestore.Transaction) -> dict[str, Any] | None:
            snapshot = ref.get(transaction=transaction)
            if not snapshot.exists:
                return None
            updated = change(snapshot.to_dict() or {})
            transaction.set(ref, updated)
            return updated

        return run(self._db.transaction())

    def list_games(self) -> list[tuple[str, dict[str, Any]]]:
        return [
            (doc.id, doc.to_dict() or {})
            for doc in self._db.collection("games").stream()
        ]

    def set_activity_enabled(
        self, game_id: str, activity_id: str, enabled: bool
    ) -> bool:
        ref = self._db.document(f"games/{game_id}")

        @firestore.transactional
        def run(transaction: firestore.Transaction) -> bool:
            snapshot = ref.get(transaction=transaction)
            activities = (
                (snapshot.to_dict() or {}).get("activities")
                if snapshot.exists
                else None
            )
            if not isinstance(activities, list):
                return False
            found = False
            for activity in activities:
                if isinstance(activity, dict) and activity.get("id") == activity_id:
                    activity["enabled"] = enabled
                    found = True
            if found:
                # Firestore no edita un elemento de un arreglo: se reescribe el arreglo entero.
                transaction.update(ref, {"activities": activities})
            return found

        return run(self._db.transaction())
