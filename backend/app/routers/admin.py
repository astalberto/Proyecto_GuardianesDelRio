"""Administración de la v1 por API, sin panel (CLAUDE.md): roles de las cuentas (ADR-0026)."""

from __future__ import annotations

from typing import Annotated

from fastapi import APIRouter, Depends

from app.auth.firebase_auth import CurrentUser, current_user
from app.dependencies import get_account_service
from app.errors import ApiError
from app.schemas.accounts import Role, RoleIn, RoleOut
from app.services.accounts import AccountService

router = APIRouter(prefix="/admin", tags=["administración"])
Service = Annotated[AccountService, Depends(get_account_service)]


def admin_user(user: Annotated[CurrentUser, Depends(current_user)]) -> CurrentUser:
    """El rol sale del claim del token, nunca del cuerpo ni de `users/{uid}`."""
    if user.role != Role.ADMIN:
        raise ApiError(403, "forbidden", "Solo un admin puede hacer esto")
    return user


Admin = Annotated[CurrentUser, Depends(admin_user)]


@router.post("/users/{uid}/role", response_model=RoleOut)
def set_role(uid: str, body: RoleIn, _: Admin, service: Service) -> RoleOut:
    """Pone el claim `role` y lo copia en `users/{uid}.role`. Llega a la app al renovar el token."""
    service.set_role(uid=uid, role=body.role)
    return RoleOut(uid=uid, role=body.role)
