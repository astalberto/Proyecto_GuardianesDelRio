"""FCM con el Admin SDK (ADR-0031): envía a un tema, nunca a tokens guardados."""

from __future__ import annotations

from firebase_admin import messaging

from app.firebase import get_app


class FcmMessenger:
    """Prioridad alta en Android: es un aviso de seguridad."""

    def send_to_topic(self, topic: str, *, title: str, body: str, data: dict[str, str]) -> None:
        message = messaging.Message(
            topic=topic,
            notification=messaging.Notification(title=title, body=body),
            data=data,
            android=messaging.AndroidConfig(priority="high"),
        )
        messaging.send(message, app=get_app())
