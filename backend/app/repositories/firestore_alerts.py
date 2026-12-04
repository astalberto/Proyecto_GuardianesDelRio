"""Alertas de crecida en Firestore (ADR-0031). Solo el backend escribe `alerts/`."""

from __future__ import annotations

from datetime import datetime
from typing import Any

from google.api_core.exceptions import AlreadyExists
from google.cloud import firestore


class FirestoreAlertStore:
    def __init__(self, client: firestore.Client) -> None:
        self._db = client

    def get_config(self) -> dict[str, Any] | None:
        snapshot = self._db.document("config/flood_watch").get()
        return snapshot.to_dict() if snapshot.exists else None

    def exists(self, alert_id: str) -> bool:
        return self._db.document(f"alerts/{alert_id}").get().exists

    def create_once(self, alert_id: str, data: dict[str, Any]) -> bool:
        """`True` si la creó; `False` si ya existía. create() falla si existe: no duplica."""
        try:
            self._db.document(f"alerts/{alert_id}").create(data)
        except AlreadyExists:
            return False
        return True

    def was_pushed(self, alert_id: str) -> bool:
        snapshot = self._db.document(f"alerts/{alert_id}").get()
        return snapshot.exists and (snapshot.to_dict() or {}).get("pushedAt") is not None

    def mark_pushed(self, alert_id: str, at: datetime) -> None:
        self._db.document(f"alerts/{alert_id}").update({"pushedAt": at})
