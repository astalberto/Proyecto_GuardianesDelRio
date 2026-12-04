"""Rutas que llama el cron (API_CONTRACTS §4): protegidas con la cabecera X-Cron-Key.

`POST /notify/flood-check` revisa el pronóstico de GEOGLOWS y crea y avisa las alertas
de crecida (ADR-0031). Mientras la API no esté en Render, el cron de GitHub Actions
corre lo mismo con `scripts/flood_check.py`.
"""

from __future__ import annotations

import hmac
from datetime import datetime
from typing import Annotated

from fastapi import APIRouter, Depends, Header

from app.config import Settings, get_settings
from app.dependencies import get_flood_watch_service, get_now
from app.errors import ApiError
from app.schemas.notifications import FloodCheckOut
from app.services.flood_watch import FloodWatchService

router = APIRouter(tags=["notificaciones"])


def cron_key_required(
    settings: Annotated[Settings, Depends(get_settings)],
    x_cron_key: Annotated[str | None, Header()] = None,
) -> None:
    expected = settings.cron_key
    if not expected:
        raise ApiError(503, "cron_not_configured", "Falta CRON_KEY en la configuración del servidor")
    if not x_cron_key or not hmac.compare_digest(x_cron_key.encode(), expected.encode()):
        raise ApiError(401, "invalid_cron_key", "X-Cron-Key ausente o inválida")


Cron = Annotated[None, Depends(cron_key_required)]
Service = Annotated[FloodWatchService, Depends(get_flood_watch_service)]
Now = Annotated[datetime, Depends(get_now)]


@router.post("/notify/flood-check", response_model=FloodCheckOut)
def flood_check(_: Cron, service: Service, now: Now) -> FloodCheckOut:
    """Una pasada de vigilancia. Idempotente: repetirla el mismo día no duplica alertas."""
    return FloodCheckOut.from_summary(service.check(now))
