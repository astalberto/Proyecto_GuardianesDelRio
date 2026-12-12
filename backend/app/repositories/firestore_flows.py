"""Caudal estimado de cada tramo en Firestore (ADR-0039). Solo el backend escribe `riverFlows/`."""

from __future__ import annotations

from typing import Any

from google.cloud import firestore


class FirestoreFlowStore:
    def __init__(self, client: firestore.Client) -> None:
        self._db = client

    def save(self, reach_id: str, data: dict[str, Any]) -> None:
        """Reemplaza el pronóstico anterior del tramo: solo interesa el último, y repetir la
        pasada deja el mismo documento."""
        self._db.document(f"riverFlows/{reach_id}").set(data)
