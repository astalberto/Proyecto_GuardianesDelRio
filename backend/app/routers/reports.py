"""POST /reports/upload-signature: firma para subir la foto de un reporte (ADR-0023)."""

from __future__ import annotations

from datetime import datetime
from typing import Annotated

from fastapi import APIRouter, Depends

from app.auth.firebase_auth import CurrentUser, current_user
from app.config import Settings, get_settings
from app.dependencies import get_now
from app.errors import ApiError
from app.schemas.reports import UploadSignatureOut
from app.services.upload_signature import sign_report_upload

router = APIRouter(tags=["reportes"])

User = Annotated[CurrentUser, Depends(current_user)]
Config = Annotated[Settings, Depends(get_settings)]
Now = Annotated[datetime, Depends(get_now)]


@router.post("/reports/upload-signature", response_model=UploadSignatureOut)
def upload_signature(user: User, settings: Config, now: Now) -> UploadSignatureOut:
    # Apagado por defecto (D9): ni con las claves puestas se firma hasta que existan
    # el consentimiento (D3), la moderación y POST /reports.
    if not settings.photo_uploads_enabled:
        raise ApiError(503, "photo_uploads_disabled", "Las fotos de reportes todavía no están habilitadas")
    # Un invitado se crea con un toque: firmarle sería abrir la subida a cualquiera (D8).
    if user.is_anonymous:
        raise ApiError(403, "account_required", "Para enviar fotos necesitas una cuenta")
    if not (settings.cloudinary_cloud_name and settings.cloudinary_api_key and settings.cloudinary_api_secret):
        raise ApiError(503, "photo_uploads_unconfigured", "Cloudinary no está configurado")
    return UploadSignatureOut(
        **sign_report_upload(
            uid=user.uid,
            cloud_name=settings.cloudinary_cloud_name,
            api_key=settings.cloudinary_api_key,
            api_secret=settings.cloudinary_api_secret,
            now=now,
        )
    )
