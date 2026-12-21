"""Quién llama: verifica el ID token de Firebase y nunca confía en un uid del cuerpo (SECURITY.md §1).

Hay tres niveles (ADR-0026):

- `current_user`: cualquier sesión, también la de un invitado (anónima).
- `account_user`: una cuenta con correo o Google; a un invitado le responde 403 `account_required`.
- `verified_user`: una cuenta con el correo verificado (para reportar); si no, 403 `email_not_verified`.
"""

from __future__ import annotations

from dataclasses import dataclass
from typing import Annotated

from fastapi import Depends, Header
from firebase_admin import auth
from google.auth.exceptions import DefaultCredentialsError

from app.errors import ApiError
from app.firebase import auth_emulator, get_app

#: Rol de quien no tiene el claim `role` (ADR-0026).
DEFAULT_ROLE = "user"


@dataclass(frozen=True)
class CurrentUser:
    uid: str
    role: str
    is_anonymous: bool
    #: Claim `email_verified` del token. Una cuenta de Google ya llega verificada.
    email_verified: bool = False
    #: `firebase.sign_in_provider`: `anonymous`, `password` o `google.com`.
    provider: str = ""


def current_user(authorization: Annotated[str | None, Header()] = None) -> CurrentUser:
    if not authorization or not authorization.startswith("Bearer "):
        raise ApiError(401, "missing_token", "Falta el token de la sesión")
    token = authorization.removeprefix("Bearer ").strip()
    if not token:
        raise ApiError(401, "missing_token", "Falta el token de la sesión")
    try:
        # El emulador de Auth no admite comprobar la revocación.
        claims = auth.verify_id_token(token, app=get_app(), check_revoked=not auth_emulator())
    except auth.CertificateFetchError as error:
        raise ApiError(503, "auth_unavailable", "No se pudo verificar la sesión; intenta otra vez") from error
    except DefaultCredentialsError as error:
        # Sin emulador de Auth y sin service account (o mal pegada en Render): es la
        # configuración del servidor, no la sesión de quien llama. Pasa al arrancar uvicorn
        # sin FIREBASE_AUTH_EMULATOR_HOST.
        raise ApiError(
            503,
            "auth_not_configured",
            "El servidor no puede verificar sesiones: define FIREBASE_AUTH_EMULATOR_HOST "
            "(emuladores), GOOGLE_APPLICATION_CREDENTIALS (Firebase real) o "
            "FIREBASE_SERVICE_ACCOUNT (Render) y reinicia la API",
        ) from error
    except (ValueError, auth.InvalidIdTokenError, auth.UserDisabledError, auth.UserNotFoundError) as error:
        # Inválido, vencido, revocado o de una cuenta ya eliminada (Expired y Revoked son
        # InvalidIdTokenError; UserNotFound llega al comprobar la revocación tras DELETE /me).
        raise ApiError(401, "invalid_token", "La sesión no es válida") from error
    provider = (claims.get("firebase") or {}).get("sign_in_provider", "")
    return CurrentUser(
        uid=claims["uid"],
        role=claims.get("role", DEFAULT_ROLE),
        is_anonymous=provider == "anonymous",
        email_verified=bool(claims.get("email_verified", False)),
        provider=provider,
    )


def account_user(user: Annotated[CurrentUser, Depends(current_user)]) -> CurrentUser:
    """Un invitado solo lee contenido: no suma progreso, no reporta ni tiene perfil (ADR-0026)."""
    if user.is_anonymous:
        raise ApiError(403, "account_required", "Para esto necesitas una cuenta")
    return user


def verified_user(user: Annotated[CurrentUser, Depends(account_user)]) -> CurrentUser:
    """Reportar exige el correo verificado, para frenar el spam (ADR-0026, decisión 4)."""
    if not user.email_verified:
        raise ApiError(403, "email_not_verified", "Verifica tu correo para reportar")
    return user
