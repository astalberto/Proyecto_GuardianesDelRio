"""Quién llama: verifica el ID token de Firebase y nunca confía en un uid del cuerpo (SECURITY.md §1)."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Annotated

from fastapi import Header
from firebase_admin import auth

from app.errors import ApiError
from app.firebase import auth_emulator, get_app


@dataclass(frozen=True)
class CurrentUser:
    uid: str
    role: str
    is_anonymous: bool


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
    except (ValueError, auth.InvalidIdTokenError, auth.UserDisabledError) as error:
        # Inválido, vencido o revocado (Expired y Revoked son InvalidIdTokenError).
        raise ApiError(401, "invalid_token", "La sesión no es válida") from error
    provider = (claims.get("firebase") or {}).get("sign_in_provider")
    return CurrentUser(uid=claims["uid"], role=claims.get("role", "child"), is_anonymous=provider == "anonymous")
