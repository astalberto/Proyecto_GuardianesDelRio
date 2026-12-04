"""Borrado de fotos con la Admin API de Cloudinary (implementa `services.photos.PhotoStore`)."""

from __future__ import annotations

from typing import Any

import cloudinary.api
import cloudinary.uploader

from app.services.photos import PhotoDeleteFailed
from app.services.upload_signature import report_folder, report_photo_id

#: Cloudinary borra hasta 1000 por llamada y avisa con `partial` si quedaron más.
MAX_ROUNDS = 20


class CloudinaryPhotoStore:
    def __init__(self, *, cloud_name: str, api_key: str, api_secret: str) -> None:
        self._credentials: dict[str, Any] = {
            "cloud_name": cloud_name,
            "api_key": api_key,
            "api_secret": api_secret,
        }

    def delete_report_photo(self, uid: str, report_id: str) -> None:
        try:
            result = cloudinary.uploader.destroy(
                report_photo_id(uid, report_id), invalidate=True, **self._credentials
            )
        except Exception as error:
            raise PhotoDeleteFailed(str(error)) from error
        if result.get("result") not in ("ok", "not found"):
            raise PhotoDeleteFailed(str(result))

    def delete_user_photos(self, uid: str) -> None:
        prefix = f"{report_folder(uid)}/"
        try:
            for _ in range(MAX_ROUNDS):
                result = cloudinary.api.delete_resources_by_prefix(
                    prefix, invalidate=True, **self._credentials
                )
                if not result.get("partial"):
                    return
        except Exception as error:
            raise PhotoDeleteFailed(str(error)) from error
        raise PhotoDeleteFailed("quedaron fotos sin borrar")
