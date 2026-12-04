"""Crear, listar y moderar reportes ciudadanos (RF-07, `POST /reports/new` y `/admin/reports`).

El `uid`, el estado y la fecha los pone el servidor; del cliente solo llega
`ReportIn`. Todo reporte nace `received` y solo la moderación lo cambia.

Idempotencia: el teléfono genera el `id` (para poder guardarlo sin conexión y
reenviarlo) y el documento es `reports/{uid}_{id}`, creado una sola vez. Un
reenvío devuelve el reporte ya guardado; el prefijo del uid impide que un
usuario choque con el ID de otro.

Moderación (`PATCH /admin/reports/{id}`, ADR-0030): un admin cambia el estado. Al
aprobar el reporte de una cuenta se registra `report_approved` por la vía de servidor
del motor de progreso, una sola vez en la vida del reporte.
"""

from __future__ import annotations

import logging
import uuid
from dataclasses import dataclass
from datetime import datetime
from typing import Any, Protocol

from app.auth.firebase_auth import CurrentUser
from app.errors import ApiError
from app.schemas.reports import Report, ReportIn, ReportStatus
from app.services.photos import (
    NoPhotoStore,
    PhotoDeleteFailed,
    PhotoStore,
    photo_delete_error,
)

logger = logging.getLogger("guardianes.reports")

#: Los estados que se ven en la capa pública del mapa (ADR-0035).
PUBLIC_STATUSES = frozenset({ReportStatus.APPROVED, ReportStatus.RESOLVED})


def public_report(data: dict[str, Any]) -> dict[str, Any]:
    """Lo único que se publica de un reporte (regla 7): ni `uid`, ni `anonymous`, ni la
    descripción, ni la foto, ni el ID del reporte, que empieza por el `uid`."""
    return {
        "category": data["category"],
        "sectorId": data["sectorId"],
        "status": data["status"],
        "updatedAt": data["moderatedAt"],
    }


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

    def get(self, report_id: str) -> dict[str, Any] | None:
        """`reports/{report_id}`, o `None` si no existe."""
        ...

    def update(self, report_id: str, fields: dict[str, Any]) -> None:
        """Cambia solo esos campos de un reporte que existe."""
        ...

    def publish(self, public_id: str, data: dict[str, Any]) -> None:
        """Escribe (o reescribe) `publicReports/{public_id}`."""
        ...

    def unpublish(self, public_id: str) -> None:
        """Borra `publicReports/{public_id}`; si no existía, no hace nada."""
        ...


class StatusNotifier(Protocol):
    """Avisa al autor que su reporte cambió de estado (`report_notifier.py`)."""

    def status_changed(self, *, uid: str, report_id: str, status: ReportStatus) -> None: ...


class ServerEvents(Protocol):
    """La vía de servidor del motor de progreso (`ProgressService.record_server_event`)."""

    def record_server_event(
        self, *, uid: str, event_type: str, ref_id: str, now: datetime
    ) -> Any: ...


@dataclass(frozen=True)
class CreatedReport:
    report: Report
    #: `False` si era un reenvío y se devolvió el que ya estaba.
    created: bool


def report_doc_id(uid: str, client_id: str) -> str:
    return f"{uid}_{client_id}"


def client_id(report_id: str, uid: str) -> str:
    """El `id` que generó el teléfono: el ID del documento sin el prefijo `{uid}_`.
    Es el `refId` de `report_approved` (ADR-0030)."""
    return report_id.removeprefix(f"{uid}_")


class ReportService:
    def __init__(
        self,
        store: ReportStore,
        events: ServerEvents | None = None,
        notifier: StatusNotifier | None = None,
        photos: PhotoStore | None = None,
    ) -> None:
        """`events` solo hace falta para moderar (aprobar registra `report_approved`);
        sin `notifier` no se avisa por push; sin `photos` no se borra ninguna foto."""
        self._store = store
        self._events = events
        self._notifier = notifier
        self._photos = photos or NoPhotoStore()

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
            "history": [{"status": ReportStatus.RECEIVED.value, "at": now}],
        }
        existing = self._store.create_once(report_id, data)
        if existing is not None:
            return CreatedReport(Report(id=report_id, **existing), created=False)
        return CreatedReport(Report(id=report_id, **data), created=True)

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
        """Borra el reporte del todo (decisión del equipo, 2026-11-28), también su foto.
        La foto va primero: si Cloudinary falla, el reporte sigue y se puede repetir."""
        data = self._store.get(report_id)
        if data is None:
            raise ApiError(404, "report_not_found", "Ese reporte no existe")
        if data.get("photoUrl"):
            uid = data["uid"]
            try:
                self._photos.delete_report_photo(uid, client_id(report_id, uid))
            except PhotoDeleteFailed as error:
                raise photo_delete_error(error) from error
        if not self._store.delete(report_id):
            raise ApiError(404, "report_not_found", "Ese reporte no existe")

    def moderate(
        self, report_id: str, *, status: ReportStatus, admin_uid: str, now: datetime
    ) -> Report:
        """Pone el estado con quién y cuándo. Si ya tenía ese estado no reescribe nada.

        Aprobar el reporte de una cuenta registra `report_approved` después de guardar el
        estado. Se intenta también si ya estaba aprobado: así un reintento repara un evento
        que falló (p. ej. `RulesUnavailable`), y el ID determinista impide sumar dos veces.
        Un invitado no suma progreso (ADR-0026): su reporte aprobado no emite el evento.
        """
        data = self._store.get(report_id)
        if data is None:
            raise ApiError(404, "report_not_found", "Ese reporte no existe")
        changed = data.get("status") != status.value
        if changed:
            history = [*data.get("history", []), {"status": status.value, "at": now}]
            fields: dict[str, Any] = {
                "status": status.value,
                "moderatedBy": admin_uid,
                "moderatedAt": now,
                "history": history,
            }
            if status in PUBLIC_STATUSES and not data.get("publicId"):
                # Al azar: el ID del reporte empieza por el uid y no se puede publicar.
                fields["publicId"] = uuid.uuid4().hex
            self._store.update(report_id, fields)
            data = {**data, **fields}
        self._sync_public(data)
        report = Report(id=report_id, **data)
        if changed and not report.anonymous:
            self._notify(report)
        if status is ReportStatus.APPROVED and not report.anonymous:
            if self._events is None:
                raise RuntimeError("ReportService necesita `events` para aprobar")
            self._events.record_server_event(
                uid=report.uid,
                event_type="report_approved",
                ref_id=client_id(report_id, report.uid),
                now=now,
            )
        return report

    def _sync_public(self, data: dict[str, Any]) -> None:
        """La capa del mapa (ADR-0035): aprobado o atendido se publica; cualquier otro
        estado lo retira. Sin cambio de estado se reescribe igual, para reparar una
        escritura que falló."""
        public_id = data.get("publicId")
        if not public_id:
            return
        if ReportStatus(data["status"]) in PUBLIC_STATUSES:
            self._store.publish(public_id, public_report(data))
        else:
            self._store.unpublish(public_id)

    def _notify(self, report: Report) -> None:
        """El aviso no es parte de la moderación: si FCM falla, el estado ya quedó guardado."""
        if self._notifier is None:
            return
        try:
            self._notifier.status_changed(
                uid=report.uid, report_id=client_id(report.id, report.uid), status=report.status
            )
        except Exception:  # FCM puede fallar de muchas formas
            logger.exception("No se pudo avisar del cambio de estado de %s", report.id)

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
