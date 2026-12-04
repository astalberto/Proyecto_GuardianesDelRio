"""Reportes en Firestore con el Admin SDK. Solo el backend escribe `reports/` (SECURITY.md)."""

from __future__ import annotations

import time
from typing import Any

from google.api_core.exceptions import AlreadyExists
from google.cloud import firestore


class FirestoreReportStore:
    def __init__(
        self, client: firestore.Client, *, sectors_ttl_seconds: float = 300
    ) -> None:
        self._db = client
        self._sectors_ttl = sectors_ttl_seconds
        self._sectors: dict[str, tuple[float, bool]] = {}

    def sector_exists(self, sector_id: str) -> bool:
        """Con caché: los sectores casi no cambian y cada lectura gasta cuota."""
        cached = self._sectors.get(sector_id)
        if cached is None or time.monotonic() - cached[0] > self._sectors_ttl:
            cached = (
                time.monotonic(),
                self._db.document(f"sectors/{sector_id}").get().exists,
            )
            self._sectors[sector_id] = cached
        return cached[1]

    def create_once(
        self, report_id: str, data: dict[str, Any]
    ) -> dict[str, Any] | None:
        ref = self._db.document(f"reports/{report_id}")
        try:
            # create() falla si el documento ya existe: un reenvío no duplica.
            ref.create(data)
        except AlreadyExists:
            return ref.get().to_dict()
        return None

    def list_reports(
        self, *, sector_id: str | None, max_docs: int
    ) -> list[tuple[str, dict[str, Any]]]:
        """Sin `order_by` ni filtros de rango: no necesita índice compuesto. El orden lo
        pone el servicio."""
        query: Any = self._db.collection("reports")
        if sector_id is not None:
            query = query.where(
                filter=firestore.FieldFilter("sectorId", "==", sector_id)
            )
        return [(doc.id, doc.to_dict() or {}) for doc in query.limit(max_docs).stream()]

    def get(self, report_id: str) -> dict[str, Any] | None:
        snapshot = self._db.document(f"reports/{report_id}").get()
        return snapshot.to_dict() if snapshot.exists else None

    def update(self, report_id: str, fields: dict[str, Any]) -> None:
        # update() falla si el documento no existe: nunca crea un reporte a medias.
        self._db.document(f"reports/{report_id}").update(fields)

    def delete(self, report_id: str) -> bool:
        """Borra el reporte y, si estaba en la capa del mapa, su copia pública."""
        ref = self._db.document(f"reports/{report_id}")
        snapshot = ref.get()
        if not snapshot.exists:
            return False
        batch = self._db.batch()
        if public_id := (snapshot.to_dict() or {}).get("publicId"):
            batch.delete(self._db.document(f"publicReports/{public_id}"))
        batch.delete(ref)
        batch.commit()
        return True

    def publish(self, public_id: str, data: dict[str, Any]) -> None:
        self._db.document(f"publicReports/{public_id}").set(data)

    def unpublish(self, public_id: str) -> None:
        self._db.document(f"publicReports/{public_id}").delete()
