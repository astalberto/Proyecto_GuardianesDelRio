"""Firma de subida de la foto de un reporte a Cloudinary (ADR-0023). Pura: sin red.

La app sube la foto directo a `uploadUrl` con estos campos y la firma. Cloudinary
rechaza la subida si cambia la carpeta, los formatos o la hora (vale una hora).
El límite de tamaño no va en la firma: necesita un *upload preset*.
"""

from __future__ import annotations

from datetime import datetime
from typing import Any

from cloudinary.utils import api_sign_request

ALLOWED_FORMATS = "jpg,png,webp"


def sign_report_upload(*, uid: str, cloud_name: str, api_key: str, api_secret: str, now: datetime) -> dict[str, Any]:
    params: dict[str, Any] = {
        "folder": f"reports/{uid}",
        "timestamp": int(now.timestamp()),
        "allowed_formats": ALLOWED_FORMATS,
    }
    return {
        "cloudName": cloud_name,
        "apiKey": api_key,
        "uploadUrl": f"https://api.cloudinary.com/v1_1/{cloud_name}/image/upload",
        "folder": params["folder"],
        "timestamp": params["timestamp"],
        "allowedFormats": ALLOWED_FORMATS,
        # El secret firma y se queda en el backend: nunca va en la respuesta.
        "signature": api_sign_request(params, api_secret),
    }
