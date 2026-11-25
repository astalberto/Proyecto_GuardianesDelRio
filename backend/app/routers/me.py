"""La propia cuenta: POST, PATCH y DELETE /me (ADR-0026). Solo con cuenta, nunca un invitado."""

from __future__ import annotations

from datetime import datetime
from typing import Annotated

from fastapi import APIRouter, Depends, Response

from app.auth.firebase_auth import CurrentUser, account_user
from app.dependencies import get_account_service, get_now
from app.schemas.accounts import AliasIn, Profile
from app.services.accounts import AccountService

router = APIRouter(tags=["cuenta"])
User = Annotated[CurrentUser, Depends(account_user)]
Service = Annotated[AccountService, Depends(get_account_service)]
Now = Annotated[datetime, Depends(get_now)]


@router.post("/me", response_model=Profile, status_code=201)
def create_me(user: User, service: Service, now: Now, response: Response) -> Profile:
    """Crea `users/{uid}` con un alias propuesto. 201 si lo creó; 200 si ya existía."""
    result = service.ensure(user=user, now=now)
    if not result.created:
        response.status_code = 200
    return result.profile


@router.patch("/me", response_model=Profile)
def update_me(body: AliasIn, user: User, service: Service) -> Profile:
    """Cambia el alias. 422 `invalid_alias` si no cumple las reglas."""
    return service.update_alias(user=user, alias=body.alias)


@router.delete("/me", status_code=204)
def delete_me(user: User, service: Service) -> Response:
    """Borra el perfil, el progreso, los eventos, los reportes y la cuenta de Auth."""
    service.delete(user=user)
    return Response(status_code=204)
