"""POST, PATCH y DELETE /me (ADR-0026), con la sesión y los almacenes reemplazados."""

from __future__ import annotations

from collections.abc import Callable
from datetime import UTC, datetime
from typing import Any

import pytest
from fakes import MemoryAccountAuth, MemoryAccountStore
from fastapi.testclient import TestClient

from app.auth.firebase_auth import CurrentUser, current_user
from app.dependencies import get_account_service, get_now
from app.main import app as api
from app.services.accounts import AccountService

NOW = datetime(2026, 12, 3, 15, 0, tzinfo=UTC)
ACCOUNT = CurrentUser(uid="cuenta-1", role="user", is_anonymous=False, email_verified=True, provider="password")
GUEST = CurrentUser(uid="invitado-1", role="user", is_anonymous=True, provider="anonymous")


@pytest.fixture
def store() -> MemoryAccountStore:
    return MemoryAccountStore()


@pytest.fixture
def auth() -> MemoryAccountAuth:
    return MemoryAccountAuth({"cuenta-1", "cuenta-2"})


@pytest.fixture
def call(store: MemoryAccountStore, auth: MemoryAccountAuth) -> Callable[..., Any]:
    def send(method: str, body: dict[str, Any] | None = None, *, user: CurrentUser | None = ACCOUNT) -> Any:
        if user is not None:
            api.dependency_overrides[current_user] = lambda: user
        api.dependency_overrides[get_now] = lambda: NOW
        api.dependency_overrides[get_account_service] = lambda: AccountService(store, auth)
        try:
            return TestClient(api).request(method, "/me", json=body)
        finally:
            api.dependency_overrides.clear()

    return send


def error_code(response: Any) -> str:
    return response.json()["error"]["code"]


def test_post_me_creates_the_profile_with_a_proposed_alias(call: Callable[..., Any], store: MemoryAccountStore) -> None:
    response = call("POST")

    assert response.status_code == 201
    body = response.json()
    assert set(body) == {"alias", "role", "provider", "pushTopic"}
    assert (body["role"], body["provider"]) == ("user", "password")
    saved = store.users["cuenta-1"]
    assert saved == {"alias": body["alias"], "role": "user", "provider": "password", "createdAt": NOW}


def test_post_me_is_idempotent(call: Callable[..., Any], store: MemoryAccountStore) -> None:
    first = call("POST")
    again = call("POST")

    assert (first.status_code, again.status_code) == (201, 200)
    assert again.json() == first.json()  # no cambia el alias que ya tenía
    assert list(store.users) == ["cuenta-1"]


def test_the_profile_never_stores_the_email_or_the_real_name(call: Callable[..., Any], store: MemoryAccountStore) -> None:
    call("POST")

    assert set(store.users["cuenta-1"]) == {"alias", "role", "provider", "createdAt"}


@pytest.mark.parametrize("method", ["POST", "PATCH", "DELETE"])
def test_a_guest_has_no_account(call: Callable[..., Any], store: MemoryAccountStore, method: str) -> None:
    response = call(method, {"alias": "Nube"} if method == "PATCH" else None, user=GUEST)

    assert (response.status_code, error_code(response)) == (403, "account_required")
    assert store.users == {}


@pytest.mark.parametrize("method", ["POST", "PATCH", "DELETE"])
def test_without_a_token_it_is_401(call: Callable[..., Any], method: str) -> None:
    assert call(method, {"alias": "Nube"} if method == "PATCH" else None, user=None).status_code == 401


def test_patch_me_changes_the_alias(call: Callable[..., Any], store: MemoryAccountStore) -> None:
    call("POST")

    response = call("PATCH", {"alias": "  Nube   Azul "})

    assert response.status_code == 200
    assert response.json()["alias"] == "Nube Azul"
    assert store.users["cuenta-1"]["alias"] == "Nube Azul"


def test_an_invalid_alias_is_422(call: Callable[..., Any], store: MemoryAccountStore) -> None:
    call("POST")
    before = store.users["cuenta-1"]["alias"]

    response = call("PATCH", {"alias": "nube@correo.com"})

    assert (response.status_code, error_code(response)) == (422, "invalid_alias")
    assert response.json()["error"]["message"]  # dice por qué, para la pantalla
    assert store.users["cuenta-1"]["alias"] == before


@pytest.mark.parametrize(
    "body",
    [{"alias": "Nube", "role": "admin"}, {"alias": "Nube", "email": "a@b.c"}, {}],
    ids=["rol", "correo", "vacío"],
)
def test_patch_me_only_accepts_the_alias(
    call: Callable[..., Any], store: MemoryAccountStore, body: dict[str, Any]
) -> None:
    call("POST")

    response = call("PATCH", body)

    assert response.status_code == 422
    assert store.users["cuenta-1"]["role"] == "user"


def test_patch_me_without_a_profile_is_404(call: Callable[..., Any]) -> None:
    response = call("PATCH", {"alias": "Nube"})

    assert (response.status_code, error_code(response)) == (404, "profile_not_found")


def test_delete_me_erases_everything_of_that_user_only(
    call: Callable[..., Any], store: MemoryAccountStore, auth: MemoryAccountAuth
) -> None:
    call("POST")
    store.users["cuenta-2"] = {"alias": "Otra", "role": "user", "provider": "password"}
    store.progress.update({"cuenta-1": {"totalPoints": 30}, "cuenta-2": {"totalPoints": 5}})
    store.events.update(
        {"cuenta-1_a_lesson_completed": {"uid": "cuenta-1"}, "cuenta-2_a_lesson_completed": {"uid": "cuenta-2"}}
    )
    store.reports.update({"cuenta-1_r1": {"uid": "cuenta-1"}, "cuenta-2_r1": {"uid": "cuenta-2"}})

    response = call("DELETE")

    assert response.status_code == 204
    assert list(store.users) == ["cuenta-2"]
    assert list(store.progress) == ["cuenta-2"]
    assert list(store.events) == ["cuenta-2_a_lesson_completed"]
    assert list(store.reports) == ["cuenta-2_r1"]
    assert auth.calls == ["delete:cuenta-1"]
    assert auth.uids == {"cuenta-2"}


def test_delete_me_twice_is_still_204(call: Callable[..., Any]) -> None:
    # Si la primera vez falló a mitad, repetirla termina el trabajo.
    assert call("DELETE").status_code == 204
    assert call("DELETE").status_code == 204


def test_the_data_is_deleted_before_the_auth_account(store: MemoryAccountStore, auth: MemoryAccountAuth) -> None:
    order: list[str] = []
    store.delete_all = lambda uid: order.append("datos")  # type: ignore[method-assign]
    auth.delete_user = lambda uid: order.append("auth")  # type: ignore[method-assign]

    AccountService(store, auth).delete(user=ACCOUNT)

    assert order == ["datos", "auth"]
