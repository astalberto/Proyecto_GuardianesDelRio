"""Crear reportes ciudadanos (RF-07, `POST /reports/new`).

El `uid`, el estado y la fecha los pone el servidor; del cliente solo llega
`ReportIn`. Todo reporte nace `received` y solo la moderación lo cambia.

Idempotencia: el teléfono genera el `id` (para poder guardarlo sin conexión y
reenviarlo) y el documento es `reports/{uid}_{id}`, creado una sola vez. Un
reenvío devuelve el reporte ya guardado; el prefijo del uid impide que un
usuario choque con el ID de otro.
"""

from __future__ import annotations

from dataclasses import dataclass
from datetime import datetime
from typing import Any, Protocol

from app.auth.firebase_auth import CurrentUser
from app.errors import ApiError
from app.schemas.reports import Report, ReportIn, ReportStatus


class ReportStore(Protocol):
    """Acceso a Firestore (o a un doble en las pruebas)."""

    def sector_exists(self, sector_id: str) -> bool: ...

    def create_once(self, report_id: str, data: dict[str, Any]) -> dict[str, Any] | None:
        """Crea `reports/{report_id}`. Si ya existía, no escribe y devuelve lo guardado;
        si lo creó, devuelve `None`."""
        ...


@dataclass(frozen=True)
class CreatedReport:
    report: Report
    #: `False` si era un reenvío y se devolvió el que ya estaba.
    created: bool


def report_doc_id(uid: str, client_id: str) -> str:
    return f"{uid}_{client_id}"


class ReportService:
    def __init__(self, store: ReportStore) -> None:
        self._store = store

    def create(
        self,
        *,
        user: CurrentUser,
        draft: ReportIn,
        now: datetime,
        photo_uploads_enabled: bool,
        cloud_name: str,
    ) -> CreatedReport:
        if not self._store.sector_exists(draft.sectorId):
            raise ApiError(422, "unknown_sector", "Ese sector no existe")
        self._check_photo(user, draft, photo_uploads_enabled, cloud_name)

        report_id = report_doc_id(user.uid, draft.id)
        data: dict[str, Any] = {
            "uid": user.uid,
            "anonymous": user.is_anonymous,
            "category": draft.category.value,
            "sectorId": draft.sectorId,
            "description": draft.description,
            "photoUrl": draft.photoUrl,
            "status": ReportStatus.RECEIVED.value,
            "createdAt": now,
            "clientCreatedAt": draft.clientCreatedAt,
        }
        existing = self._store.create_once(report_id, data)
        if existing is not None:
            return CreatedReport(Report(id=report_id, **existing), created=False)
        return CreatedReport(Report(id=report_id, **data), created=True)

    @staticmethod
    def _check_photo(user: CurrentUser, draft: ReportIn, enabled: bool, cloud_name: str) -> None:
        if not enabled:
            # Sin fotos (D9) no se acepta una URL: nadie la pudo firmar.
            if draft.photoUrl is not None:
                raise ApiError(422, "photo_uploads_disabled", "Las fotos de reportes todavía no están habilitadas")
            return
        if draft.photoUrl is None:
            if draft.needs_photo():
                raise ApiError(422, "photo_required", "Este tipo de reporte necesita una foto")
            return
        # Solo fotos subidas con nuestra firma, a la carpeta del usuario (ADR-0023).
        prefix = f"https://res.cloudinary.com/{cloud_name}/"
        if not draft.photoUrl.startswith(prefix) or f"/reports/{user.uid}/" not in draft.photoUrl:
            raise ApiError(422, "invalid_photo", "La foto no se subió con la firma de la app")
