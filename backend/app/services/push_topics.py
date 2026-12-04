"""Tema de FCM de una cuenta (ADR-0034): el aviso de que un reporte cambió de estado.

El tema sale de un HMAC del `uid` con `PUSH_TOPIC_SECRET`: es estable, no deja adivinar
el de otra cuenta y no se guarda en ningún lado. La app lo recibe en `POST /me` y se
suscribe; el backend no guarda tokens ni datos del teléfono (ADR-0031).
"""

from __future__ import annotations

import hashlib
import hmac

PREFIX = "acct-"


def account_topic(uid: str, secret: str) -> str | None:
    """`acct-` y 32 caracteres hexadecimales. `None` sin secreto: entonces no hay aviso."""
    if not secret:
        return None
    digest = hmac.new(secret.encode(), uid.encode(), hashlib.sha256).hexdigest()
    return PREFIX + digest[:32]
