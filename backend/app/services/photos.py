"""Borrar las fotos de los reportes en Cloudinary (ADR-0023, regla 7).

"Eliminar mi cuenta" borra todo, también las fotos: `reports/{uid}/` entera. Borrar un
reporte borra su foto, `reports/{uid}/{id}`. Se borra la foto antes que el documento:
si Cloudinary falla, la llamada da 503 y se puede repetir sin dejar una foto huérfana.
"""

from __future__ import annotations

from typing import Protocol

from app.errors import ApiError


class PhotoStore(Protocol):
    """Cloudinary (`repositories/cloudinary_photos.py`) o un doble en las pruebas."""

    def delete_report_photo(self, uid: str, report_id: str) -> None:
        """Borra la foto del reporte `report_id` (el `id` del teléfono); si no hay, nada."""
        ...

    def delete_user_photos(self, uid: str) -> None:
        """Borra todas las fotos de `uid`."""
        ...


class NoPhotoStore:
    """Sin Cloudinary configurado no hay fotos que borrar."""

    def delete_report_photo(self, uid: str, report_id: str) -> None:
        return None

    def delete_user_photos(self, uid: str) -> None:
        return None


class PhotoDeleteFailed(Exception):
    """Cloudinary no respondió o rechazó el borrado."""


def photo_delete_error(error: PhotoDeleteFailed) -> ApiError:
    return ApiError(503, "photo_delete_failed", f"No se pudieron borrar las fotos: {error}")
