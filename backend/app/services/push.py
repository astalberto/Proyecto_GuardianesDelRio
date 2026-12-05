"""Envío de notificaciones push por tema de FCM (ADR-0031).

Se envía a un tema (`flood-alerts`, `flood-alerts-{zona}` o el opaco de una cuenta) y no a
tokens: el backend no guarda ningún token ni dato del teléfono. `channel` es el canal de
Android donde se muestra (`flood_alerts`, de importancia alta, ADR-0037); sin él, el canal
por defecto. La implementación con FCM está en `repositories/fcm_messenger.py`.
FCM no tiene emulador, así que con el Emulator Suite se usa `LogMessenger`, que solo
deja el mensaje en el log.
"""

from __future__ import annotations

import logging
from typing import Protocol

logger = logging.getLogger("guardianes.push")


class PushMessenger(Protocol):
    def send_to_topic(
        self, topic: str, *, title: str, body: str, data: dict[str, str], channel: str | None = None
    ) -> None: ...


class LogMessenger:
    """Para los emuladores y las pruebas manuales: no envía nada."""

    def send_to_topic(
        self, topic: str, *, title: str, body: str, data: dict[str, str], channel: str | None = None
    ) -> None:
        logger.info("Push (sin enviar) a %s [%s]: %s | %s | %s", topic, channel, title, body, data)
