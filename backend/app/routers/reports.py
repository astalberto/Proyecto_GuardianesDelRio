"""POST /reports/new, GET /reports/all y POST /reports/upload-signature (RF-07, ADR-0023)."""

from __future__ import annotations

from datetime import datetime
from typing import Annotated

from fastapi import APIRouter, Depends, Query, Response

from app.auth.firebase_auth import CurrentUser, current_user, verified_user
from app.config import Settings, get_settings
from app.dependencies import get_now, get_report_service
from app.errors import ApiError
from app.schemas.reports import PublicReportList, Report, ReportIn, UploadSignatureOut
from app.services.reports import ReportService
from app.services.upload_signature import sign_report_upload

router = APIRouter(tags=["reportes"])
User = Annotated[CurrentUser, Depends(current_user)]
#: Reportar exige una cuenta con el correo verificado (ADR-0026, decisión 4).
VerifiedUser = Annotated[CurrentUser, Depends(verified_user)]
Config = Annotated[Settings, Depends(get_settings)]
Service = Annotated[ReportService, Depends(get_report_service)]
Now = Annotated[datetime, Depends(get_now)]


@router.post("/reports/upload-signature", response_model=UploadSignatureOut)
def upload_signature(user: User, settings: Config, now: Now) -> UploadSignatureOut:
    # Apagado por defecto (D9): ni con las claves puestas se firma hasta que existan
    # la moderación y la foto en la app.
    if not settings.photo_uploads_enabled:
        raise ApiError(
            503,
            "photo_uploads_disabled",
            "Las fotos de reportes todavía no están habilitadas",
        )
    # Un invitado se crea con un toque: firmarle sería abrir la subida a cualquiera (D8).
    if user.is_anonymous:
        raise ApiError(
            403, "account_required", "Para enviar fotos necesitas una cuenta"
        )
    if not user.email_verified:
        raise ApiError(
            403, "email_not_verified", "Verifica tu correo para enviar fotos"
        )
    if not (
        settings.cloudinary_cloud_name
        and settings.cloudinary_api_key
        and settings.cloudinary_api_secret
    ):
        raise ApiError(
            503, "photo_uploads_unconfigured", "Cloudinary no está configurado"
        )
    return UploadSignatureOut(
        **sign_report_upload(
            uid=user.uid,
            cloud_name=settings.cloudinary_cloud_name,
            api_key=settings.cloudinary_api_key,
            api_secret=settings.cloudinary_api_secret,
            now=now,
        )
    )


@router.post("/reports/new", response_model=Report, status_code=201)
def create_report(
    draft: ReportIn,
    user: VerifiedUser,
    settings: Config,
    service: Service,
    now: Now,
    response: Response,
) -> Report:
    """Crea un reporte `received`. Un invitado recibe 403 `account_required` y una cuenta
    sin verificar, 403 `email_not_verified` (ADR-0026).

    201 si lo creó; 200 con el mismo reporte si era un reenvío del teléfono.
    """
    result = service.create(
        user=user,
        draft=draft,
        now=now,
        photo_uploads_enabled=settings.photo_uploads_enabled,
        cloud_name=settings.cloudinary_cloud_name,
    )
    if not result.created:
        response.status_code = 200
    return result.report


@router.get(
    "/reports/all",
    response_model=PublicReportList,
    dependencies=[Depends(current_user)],
)
def list_reports(
    service: Service,
    sector_id: Annotated[
        str | None, Query(alias="sectorId", min_length=1, max_length=40)
    ] = None,
    limit: Annotated[int, Query(ge=1, le=100)] = 50,
) -> PublicReportList:
    """Todos los reportes, con cualquier estado, del más nuevo al más viejo. Basta una
    sesión, también la de un invitado. No trae nada que identifique a quien reportó
    (ni uid, ni el ID del documento, ni la foto). `sectorId` filtra por sector.
    """
    return PublicReportList(
        reports=service.list_public(sector_id=sector_id, limit=limit)
    )
