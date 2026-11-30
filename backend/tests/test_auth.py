"""La dependencia de sesión: verifica el ID token con el Admin SDK (SECURITY.md §1)."""

from __future__ import annotations

from typing import Any

import pytest
from firebase_admin import auth
from google.auth.exceptions import DefaultCredentialsError

from app.auth import firebase_auth
from app.auth.firebase_auth import (
    CurrentUser,
    account_user,
    current_user,
    verified_user,
)
from app.errors import ApiError


class FakeVerifier:
    """Reemplaza `auth.verify_id_token`: recuerda cómo lo llamaron y devuelve `claims`."""

    def __init__(self) -> None:
        self.calls: list[dict[str, Any]] = []
        self.claims: dict[str, Any] = {"uid": "u1", "firebase": {"sign_in_provider": "anonymous"}}
        self.error: Exception | None = None

    def __call__(self, token: str, **kwargs: Any) -> dict[str, Any]:
        self.calls.append({"token": token, **kwargs})
        if self.error is not None:
            raise self.error
        return self.claims


@pytest.fixture
def verifier(monkeypatch: pytest.MonkeyPatch) -> FakeVerifier:
    fake = FakeVerifier()
    monkeypatch.setattr(firebase_auth.auth, "verify_id_token", fake)
    monkeypatch.setattr(firebase_auth, "get_app", lambda: None)
    monkeypatch.delenv("FIREBASE_AUTH_EMULATOR_HOST", raising=False)
    return fake


def test_revocation_is_checked_outside_the_emulator(verifier: FakeVerifier) -> None:
    current_user("Bearer token-1")

    assert verifier.calls == [{"token": "token-1", "app": None, "check_revoked": True}]


def test_the_auth_emulator_skips_the_revocation_check(
    verifier: FakeVerifier, monkeypatch: pytest.MonkeyPatch
) -> None:
    # El emulador de Auth no admite comprobar la revocación.
    monkeypatch.setenv("FIREBASE_AUTH_EMULATOR_HOST", "127.0.0.1:9099")

    current_user("Bearer token-1")

    assert verifier.calls[0]["check_revoked"] is False


def test_a_guest_token_is_anonymous_with_the_default_role(verifier: FakeVerifier) -> None:
    user = current_user("Bearer token-1")

    assert (user.uid, user.role, user.is_anonymous, user.email_verified) == ("u1", "user", True, False)


def test_an_account_token_keeps_its_role(verifier: FakeVerifier) -> None:
    verifier.claims = {
        "uid": "m1",
        "role": "moderator",
        "email_verified": True,
        "firebase": {"sign_in_provider": "google.com"},
    }

    user = current_user("Bearer token-2")

    assert (user.uid, user.role, user.is_anonymous) == ("m1", "moderator", False)
    assert (user.email_verified, user.provider) == (True, "google.com")


def test_a_guest_is_rejected_where_an_account_is_required() -> None:
    guest = CurrentUser(uid="u1", role="user", is_anonymous=True)

    with pytest.raises(ApiError) as raised:
        account_user(guest)

    assert (raised.value.status, raised.value.code) == (403, "account_required")


def test_reporting_needs_a_verified_email() -> None:
    unverified = CurrentUser(uid="c1", role="user", is_anonymous=False)
    verified = CurrentUser(uid="c1", role="user", is_anonymous=False, email_verified=True)

    with pytest.raises(ApiError) as raised:
        verified_user(unverified)

    assert (raised.value.status, raised.value.code) == (403, "email_not_verified")
    assert verified_user(verified) == verified


@pytest.mark.parametrize("header", [None, "", "Basic abc", "Bearer", "Bearer   "])
def test_a_missing_token_is_401(verifier: FakeVerifier, header: str | None) -> None:
    with pytest.raises(ApiError) as raised:
        current_user(header)

    assert (raised.value.status, raised.value.code) == (401, "missing_token")
    assert verifier.calls == []


@pytest.mark.parametrize(
    "error",
    [
        auth.InvalidIdTokenError("firma inválida"),
        auth.ExpiredIdTokenError("vencido", cause=None),
        auth.RevokedIdTokenError("revocado"),
        auth.UserDisabledError("deshabilitado"),
        auth.UserNotFoundError("eliminada"),
        ValueError("no es un JWT"),
    ],
    ids=["inválido", "vencido", "revocado", "deshabilitado", "cuenta eliminada", "mal formado"],
)
def test_a_rejected_token_is_401(verifier: FakeVerifier, error: Exception) -> None:
    verifier.error = error

    with pytest.raises(ApiError) as raised:
        current_user("Bearer token-1")

    assert (raised.value.status, raised.value.code) == (401, "invalid_token")


def test_when_google_keys_cannot_be_fetched_it_is_503(verifier: FakeVerifier) -> None:
    verifier.error = auth.CertificateFetchError("sin red", cause=None)

    with pytest.raises(ApiError) as raised:
        current_user("Bearer token-1")

    assert (raised.value.status, raised.value.code) == (503, "auth_unavailable")


def test_missing_server_credentials_is_a_clear_503(monkeypatch: pytest.MonkeyPatch) -> None:
    # uvicorn arrancado sin FIREBASE_AUTH_EMULATOR_HOST ni service account: no es culpa
    # del token de quien llama, así que no es un 401 ni un 500 sin explicación.
    def no_credentials(*_: Any, **__: Any) -> dict[str, Any]:
        raise DefaultCredentialsError("Your default credentials were not found")

    monkeypatch.setattr(firebase_auth.auth, "verify_id_token", no_credentials)
    monkeypatch.setattr(firebase_auth, "get_app", lambda: None)

    with pytest.raises(ApiError) as caught:
        current_user("Bearer cualquier-token")

    assert (caught.value.status, caught.value.code) == (503, "auth_not_configured")
    assert "FIREBASE_AUTH_EMULATOR_HOST" in caught.value.message
