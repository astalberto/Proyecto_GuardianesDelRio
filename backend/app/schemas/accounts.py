"""Cuerpos de `/me` y `/admin/users/{uid}/role` (API_CONTRACTS §4, ADR-0026).

`users/{uid}` guarda solo `{alias, role, provider, createdAt}`: ni correo ni nombre real
(DATA_MODEL `User`, regla 7). El correo vive solo en Firebase Auth.
"""

from __future__ import annotations

from datetime import datetime
from enum import StrEnum

from pydantic import BaseModel, ConfigDict, Field


class Role(StrEnum):
    """Roles por custom claims (SECURITY.md §2). La copia en `users/{uid}.role` es solo para la UI."""

    USER = "user"
    ADMIN = "admin"


class Profile(BaseModel):
    """Lo que devuelve la API de la propia cuenta."""

    alias: str
    role: str
    provider: str
    #: Tema de FCM de la cuenta para el aviso de sus reportes (ADR-0034). `None` si el
    #: servidor no tiene `PUSH_TOPIC_SECRET`.
    pushTopic: str | None = None


class AliasIn(BaseModel):
    """`PATCH /me`. Un campo de más (`role`, `email`) es un 422: solo se cambia el alias."""

    model_config = ConfigDict(extra="forbid")

    # El límite real (20) lo aplica `services/alias.py` con su propio código de error;
    # este solo evita cuerpos enormes.
    alias: str = Field(max_length=100)


class RoleIn(BaseModel):
    model_config = ConfigDict(extra="forbid")

    role: Role


class RoleOut(BaseModel):
    uid: str
    role: Role


class AdminAccount(BaseModel):
    """Una cuenta tal como la ve el admin en `GET /admin/users`: sin correo ni nombre real
    (regla 7); el correo vive solo en Firebase Auth."""

    uid: str
    alias: str
    role: str
    provider: str
    createdAt: datetime | None = None


class AdminAccountList(BaseModel):
    users: list[AdminAccount]
