"""Reportes ciudadanos (RF-07): DATA_MODEL `Report` y API_CONTRACTS §4.

- `ReportIn` es el cuerpo de `POST /reports`. El `uid`, el estado y las fechas
  nunca vienen del cliente: los pone el servidor (SECURITY.md §1).
- `Report` es el documento `reports/{reportId}` y la respuesta de la API.
- La ubicación es el sector elegido (`sectorId`), no coordenadas: no se guarda
  dónde está el niño (plan §2.4, regla 7). Que el sector exista lo comprueba el
  servicio contra `sectors/`, no una lista fija aquí.
- Los valores coinciden con `features/reports/domain/entities/report.dart`.
"""

from __future__ import annotations

from datetime import datetime
from enum import StrEnum

from pydantic import BaseModel, ConfigDict, Field, field_validator

#: DATA_MODEL `Report.validations`: descripción de hasta 500 caracteres.
MAX_DESCRIPTION = 500


class ReportCategory(StrEnum):
    """Qué se vio. La etiqueta en español la pone la app."""

    TRASH = "trash"
    SEWAGE = "sewage"
    DEBRIS = "debris"
    SMELL = "smell"
    FLOOD = "flood"
    LANDSLIDE = "landslide"


class ReportStatus(StrEnum):
    """Lo cambia solo la moderación (`PATCH /admin/reports/{id}`)."""

    RECEIVED = "received"  # Recibido: así nace todo reporte
    IN_REVIEW = "in_review"  # En revisión
    APPROVED = "approved"  # Aprobado: visible en la capa del mapa
    RESOLVED = "resolved"  # Atendido
    REJECTED = "rejected"  # No publicado: la moderación no lo muestra en el mapa


class ReportIn(BaseModel):
    """Cuerpo de `POST /reports/new`."""

    # Un campo de más (uid, status, createdAt…) es un 422: los pone el servidor.
    model_config = ConfigDict(extra="forbid")
    #: Lo genera el teléfono al crear el reporte, aunque no haya conexión. Si el
    #: envío se repite, el servidor devuelve el que ya guardó (idempotencia).
    id: str = Field(pattern=r"^[A-Za-z0-9_-]{8,64}$")
    #: Cuándo lo hizo el usuario; `createdAt` es cuándo llegó al servidor.
    clientCreatedAt: datetime | None = None
    category: ReportCategory
    sectorId: str = Field(min_length=1, max_length=40)
    description: str | None = Field(default=None, max_length=MAX_DESCRIPTION)
    #: URL de Cloudinary de una subida firmada por `/reports/upload-signature`.
    #: Opcional mientras las fotos estén apagadas (ADR-0023); con ellas
    #: encendidas, el servicio la exige salvo en `smell`.
    photoUrl: str | None = Field(default=None, max_length=500)

    @field_validator("description")
    @classmethod
    def _blank_is_none(cls, value: str | None) -> str | None:
        """Un texto en blanco es lo mismo que no escribir nada."""
        if value is None:
            return None
        value = value.strip()
        return value or None

    def needs_photo(self) -> bool:
        return self.category is not ReportCategory.SMELL


class StatusChange(BaseModel):
    """Un paso del historial del reporte: a qué estado pasó y cuándo (ADR-0034). No dice
    quién lo cambió: el historial lo lee el autor."""

    status: ReportStatus
    at: datetime


class Report(BaseModel):
    """Documento `reports/{reportId}`; también la respuesta de la API."""

    id: str
    uid: str
    #: Lo creó un invitado (cuenta anónima). El `uid` se guarda igual, para que
    #: pueda leer los suyos; nunca se publica (ranking y mapa van sin uid).
    anonymous: bool
    category: ReportCategory
    sectorId: str
    description: str | None = None
    photoUrl: str | None = None
    status: ReportStatus = ReportStatus.RECEIVED
    createdAt: datetime
    clientCreatedAt: datetime | None = None
    moderatedBy: str | None = None
    moderatedAt: datetime | None = None
    #: Cada cambio de estado con su fecha, desde "Recibido". Un reporte anterior a
    #: ADR-0034 no lo trae.
    history: list[StatusChange] = Field(default_factory=list)


class UploadSignatureIn(BaseModel):
    """Cuerpo opcional de `POST /reports/upload-signature`: el `id` del reporte que lleva
    la foto. Con él la foto se llama `reports/{uid}/{reportId}` (ADR-0023)."""

    model_config = ConfigDict(extra="forbid")
    reportId: str = Field(pattern=r"^[A-Za-z0-9_-]{8,64}$")


class UploadSignatureOut(BaseModel):
    """Respuesta de `POST /reports/upload-signature` (ADR-0023). La app manda a
    `uploadUrl` justo los campos firmados: `public_id` si hay `publicId` y si no
    `folder`, `upload_preset` si hay `uploadPreset`, más `timestamp`, `allowed_formats`,
    `api_key` y `signature`."""

    cloudName: str
    apiKey: str
    uploadUrl: str
    folder: str
    timestamp: int
    allowedFormats: str
    signature: str
    publicId: str | None = None
    uploadPreset: str | None = None


class ModerationIn(BaseModel):
    """Cuerpo de `PATCH /admin/reports/{id}` (ADR-0030). Quién y cuándo los pone el servidor."""

    model_config = ConfigDict(extra="forbid")
    status: ReportStatus

    @field_validator("status")
    @classmethod
    def _not_back_to_received(cls, value: ReportStatus) -> ReportStatus:
        """Un reporte moderado no vuelve a "Recibido"."""
        if value is ReportStatus.RECEIVED:
            raise ValueError("received no es un estado de moderación")
        return value


class AdminReportList(BaseModel):
    """Respuesta de `GET /admin/reports`: del más nuevo al más viejo, con todos los campos."""

    reports: list[Report]

