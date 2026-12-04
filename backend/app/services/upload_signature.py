"""Firma de subida de la foto de un reporte a Cloudinary (ADR-0023). Pura: sin red.

La app sube la foto directo a `uploadUrl` con estos campos y la firma. Cloudinary
rechaza la subida si cambia la carpeta, los formatos o la hora (vale una hora).
El límite de tamaño no va en la firma: lo pone el *upload preset* firmado, si hay uno.

Con `report_id` la foto se llama `reports/{uid}/{report_id}`: reintentar la subida
reemplaza la misma foto, y borrar el reporte sabe cuál borrar (ADR-0023). El nombre
completo va en `public_id` y no en `folder`, porque en las cuentas con carpetas
dinámicas `folder` no forma parte del nombre.
"""

from __future__ import annotations

from datetime import datetime
from typing import Any

from cloudinary.utils import api_sign_request

ALLOWED_FORMATS = "jpg,png,webp"


def report_photo_id(uid: str, report_id: str) -> str:
    """El `public_id` de la foto de un reporte en Cloudinary."""
    return f"{report_folder(uid)}/{report_id}"


def report_folder(uid: str) -> str:
    return f"reports/{uid}"


def sign_report_upload(
    *,
    uid: str,
    cloud_name: str,
    api_key: str,
    api_secret: str,
    now: datetime,
    report_id: str | None = None,
    upload_preset: str = "",
) -> dict[str, Any]:
    params: dict[str, Any] = {
        "timestamp": int(now.timestamp()),
        "allowed_formats": ALLOWED_FORMATS,
    }
    if report_id is None:
        params["folder"] = report_folder(uid)
    else:
        params["public_id"] = report_photo_id(uid, report_id)
    if upload_preset:
        params["upload_preset"] = upload_preset
    return {
        "cloudName": cloud_name,
        "apiKey": api_key,
        "uploadUrl": f"https://api.cloudinary.com/v1_1/{cloud_name}/image/upload",
        "folder": report_folder(uid),
        "publicId": params.get("public_id"),
        "uploadPreset": params.get("upload_preset"),
        "timestamp": params["timestamp"],
        "allowedFormats": ALLOWED_FORMATS,
        # El secret firma y se queda en el backend: nunca va en la respuesta.
        "signature": api_sign_request(params, api_secret),
    }
