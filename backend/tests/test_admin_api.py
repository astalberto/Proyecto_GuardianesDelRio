"""POST /admin/users/{uid}/role (ADR-0026): solo un admin asigna roles."""

from __future__ import annotations

from collections.abc import Callable
from typing import Any

import pytest
from fakes import MemoryAccountAuth, MemoryAccountStore
from fastapi.testclient import TestClient

from app.auth.firebase_auth import CurrentUser, current_user
from app.dependencies import get_account_service
from app.main import app as api
from app.services.accounts import AccountService

ADMIN = CurrentUser(uid="admin-1", role="admin", is_anonymous=False, email_verified=True)


@pytest.fixture
def store() -> MemoryAccountStore:
    store = MemoryAccountStore()
    store.users["cuenta-1"] = {"alias": "Nube", "role": "user", "provider": "password"}
    return store


@pytest.fixture
def auth() -> MemoryAccountAuth:
    return MemoryAccountAuth({"admin-1", "cuenta-1", "sin-perfil"})


@pytest.fixture
def assign(store: MemoryAccountStore, auth: MemoryAccountAuth) -> Callable[..., Any]:
    def send(uid: str, body: dict[str, Any], *, user: CurrentUser | None = ADMIN) -> Any:
        if user is not None:
            api.dependency_overrides[current_user] = lambda: user
        api.dependency_overrides[get_account_service] = lambda: AccountService(store, auth)
        try:
            return TestClient(api).post(f"/admin/users/{uid}/role", json=body)
        finally:
            api.dependency_overrides.clear()

    return send


def error_code(response: Any) -> str:
    return response.json()["error"]["code"]


def test_an_admin_assigns_a_role(
    assign: Callable[..., Any], store: MemoryAccountStore, auth: MemoryAccountAuth
) -> None:
    response = assign("cuenta-1", {"role": "admin"})

    assert response.status_code == 200
    assert response.json() == {"uid": "cuenta-1", "role": "admin"}
    assert auth.roles == {"cuenta-1": "admin"}  # el claim, fuente de verdad
    assert store.users["cuenta-1"]["role"] == "admin"  # la copia para la UI


def test_an_account_without_profile_still_gets_the_claim(
    assign: Callable[..., Any], store: MemoryAccountStore, auth: MemoryAccountAuth
) -> None:
    assert assign("sin-perfil", {"role": "admin"}).status_code == 200
    assert auth.roles == {"sin-perfil": "admin"}
    assert "sin-perfil" not in store.users


@pytest.mark.parametrize(
    "caller",
    [
        CurrentUser(uid="cuenta-1", role="user", is_anonymous=False, email_verified=True),
        # Un token con el rol viejo `moderator` (ya no existe) no es admin.
        CurrentUser(uid="mod-1", role="moderator", is_anonymous=False, email_verified=True),
        CurrentUser(uid="invitado-1", role="user", is_anonymous=True),
    ],
    ids=["user", "moderator", "invitado"],
)
def test_only_an_admin_can_assign(assign: Callable[..., Any], auth: MemoryAccountAuth, caller: CurrentUser) -> None:
    response = assign("cuenta-1", {"role": "admin"}, user=caller)

    assert (response.status_code, error_code(response)) == (403, "forbidden")
    assert auth.roles == {}


def test_an_unknown_account_is_404(assign: Callable[..., Any]) -> None:
    response = assign("no-existe", {"role": "admin"})

    assert (response.status_code, error_code(response)) == (404, "user_not_found")


@pytest.mark.parametrize("role", ["moderator", "child", "teacher", "parent", "ADMIN", ""])
def test_only_the_two_roles_exist(assign: Callable[..., Any], auth: MemoryAccountAuth, role: str) -> None:
    assert assign("cuenta-1", {"role": role}).status_code == 422
    assert auth.roles == {}


def test_without_a_token_it_is_401(assign: Callable[..., Any]) -> None:
    assert assign("cuenta-1", {"role": "admin"}, user=None).status_code == 401
