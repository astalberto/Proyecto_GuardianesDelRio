"""FCM con el Admin SDK (ADR-0031): envía a un tema, nunca a tokens guardados."""

from __future__ import annotations

from firebase_admin import messaging

from app.firebase import get_app


class FcmMessenger:
    """Prioridad alta en Android: es un aviso de seguridad. Con `channel`, Android lo muestra
    en ese canal (`flood_alerts` es de importancia alta: suena y aparece arriba, ADR-0037)."""

    def send_to_topic(
        self, topic: str, *, title: str, body: str, data: dict[str, str], channel: str | None = None
    ) -> None:
        message = messaging.Message(
            topic=topic,
            notification=messaging.Notification(title=title, body=body),
            data=data,
            android=messaging.AndroidConfig(priority="high", notification=android_notification(data, channel)),
        )
        messaging.send(message, app=get_app())


def android_notification(data: dict[str, str], channel: str | None) -> messaging.AndroidNotification | None:
    """Con `alertId`, el aviso lleva ese `tag`: si la próxima pasada lo reenvía (falló otro tema),
    reemplaza al de la bandeja en vez de mostrarse dos veces."""
    tag = data.get("alertId")
    if channel is None and tag is None:
        return None
    return messaging.AndroidNotification(channel_id=channel, tag=tag)
