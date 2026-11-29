"""Crear y listar reportes ciudadanos (RF-07, `POST /reports/new` y `GET /reports`).

El `uid`, el estado y la fecha los pone el servidor; del cliente solo llega
`ReportIn`. Todo reporte nace `received` y solo la moderación lo cambia.

Idempotencia: el teléfono genera el `id` (para poder guardarlo sin conexión y
reenviarlo) y el documento es `reports/{uid}_{id}`, creado una sola vez. Un
reenvío devuelve el reporte ya guardado; el prefijo del uid impide que un
usuario choque con el ID de otro.

Listado (`GET /reports/all`): todos los reportes, con cualquier estado, sin nada
que identifique a quien los hizo.
"""

from __future__ import annotations

import hashlib
from dataclasses import dataclass
from datetime import datetime
from typing import Any, Protocol

from app.auth.firebase_auth import CurrentUser
from app.errors import ApiError
from app.schemas.reports import (
    PublicReport,
    Report,
    ReportCategory,
    ReportIn,
    ReportStatus,
)

#: Cuántos documentos lee como máximo un listado. Firestore cobra por documento
#: leído y el listado se ordena aquí (sin índice compuesto): es el techo de cuota.
MAX_SCAN = 500


class ReportStore(Protocol):
    """Acceso a Firestore (o a un doble en las pruebas)."""

    def sector_exists(self, sector_id: str) -> bool: ...

    def create_once(
        self, report_id: str, data: dict[str, Any]
    ) -> dict[str, Any] | None:
        """Crea `reports/{report_id}`. Si ya existía, no escribe y devuelve lo guardado;
        si lo creó, devuelve `None`."""
        ...

    def list_reports(
        self, *, sector_id: str | None, max_docs: int
    ) -> list[tuple[str, dict[str, Any]]]:
        """Hasta `max_docs` reportes (de ese sector, si se pide), con cualquier estado,
        como `(id del documento, datos)`, sin orden garantizado."""
        ...

    def delete(self, report_id: str) -> bool:
        """Borra `reports/{report_id}`. `False` si no existía."""
        ...


@dataclass(frozen=True)
class CreatedReport:
    report: Report
    #: `False` si era un reenvío y se devolvió el que ya estaba.
    created: bool


def report_doc_id(uid: str, client_id: str) -> str:
    return f"{uid}_{client_id}"


def public_id(doc_id: str) -> str:
    """ID estable que no deja ver el `uid` del documento (`{uid}_{id}`)."""
    return hashlib.sha256(doc_id.encode()).hexdigest()[:20]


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

    def list_public(self, *, sector_id: str | None, limit: int) -> list[PublicReport]:
        """Todos los reportes, con cualquier estado, del más nuevo al más viejo. Un
        documento con datos que no se entienden se salta: no tumba el listado entero."""
        found = self._store.list_reports(sector_id=sector_id, max_docs=MAX_SCAN)
        reports: list[PublicReport] = []
        for doc_id, data in found:
            try:
                reports.append(
                    PublicReport(
                        id=public_id(doc_id),
                        category=ReportCategory(data["category"]),
                        sectorId=data["sectorId"],
                        description=data.get("description"),
                        status=ReportStatus(data["status"]),
                        createdAt=data["createdAt"],
                    )
                )
            except (KeyError, ValueError):
                continue
        reports.sort(key=lambda report: report.createdAt, reverse=True)
        return reports[:limit]

    def list_admin(
        self, *, sector_id: str | None, status: ReportStatus | None, limit: int
    ) -> list[Report]:
        """Para el admin: todos, con todos sus campos (también el `uid`), del más nuevo al
        más viejo. Un documento que no se entiende se salta."""
        found = self._store.list_reports(sector_id=sector_id, max_docs=MAX_SCAN)
        reports: list[Report] = []
        for doc_id, data in found:
            if status is not None and data.get("status") != status.value:
                continue
            try:
                reports.append(Report(id=doc_id, **data))
            except ValueError:
                continue
        reports.sort(key=lambda report: report.createdAt, reverse=True)
        return reports[:limit]

    def delete(self, report_id: str) -> None:
        """Borra el reporte del todo (decisión del equipo, 2026-11-28)."""
        if not self._store.delete(report_id):
            raise ApiError(404, "report_not_found", "Ese reporte no existe")

    @staticmethod
    def _check_photo(
        user: CurrentUser, draft: ReportIn, enabled: bool, cloud_name: str
    ) -> None:
        if not enabled:
            # Sin fotos (D9) no se acepta una URL: nadie la pudo firmar.
            if draft.photoUrl is not None:
                raise ApiError(
                    422,
                    "photo_uploads_disabled",
                    "Las fotos de reportes todavía no están habilitadas",
                )
            return
        if draft.photoUrl is None:
            if draft.needs_photo():
                raise ApiError(
                    422, "photo_required", "Este tipo de reporte necesita una foto"
                )
            return
        # Solo fotos subidas con nuestra firma, a la carpeta del usuario (ADR-0023).
        prefix = f"https://res.cloudinary.com/{cloud_name}/"
        if (
            not draft.photoUrl.startswith(prefix)
            or f"/reports/{user.uid}/" not in draft.photoUrl
        ):
            raise ApiError(
                422, "invalid_photo", "La foto no se subió con la firma de la app"
            )
