"""POST /reports/upload-signature (ADR-0023, decisiones D8 y D9). Con un secret de prueba."""

from __future__ import annotations

import hashlib
from collections.abc import Callable
from datetime import UTC, datetime
from typing import Any

import pytest
from fastapi.testclient import TestClient

from app.auth.firebase_auth import CurrentUser, current_user
from app.config import Settings, get_settings
from app.dependencies import get_now
from app.main import app as api

SECRET = "secreto-de-prueba"
NOW = datetime(2026, 11, 18, 15, 0, tzinfo=UTC)
ACCOUNT = CurrentUser(uid="cuenta-1", role="user", is_anonymous=False, email_verified=True, provider="password")
UNVERIFIED = CurrentUser(uid="cuenta-2", role="user", is_anonymous=False, provider="password")
GUEST = CurrentUser(uid="invitado-1", role="user", is_anonymous=True, provider="anonymous")


def settings(**overrides: Any) -> Settings:
    values = {
        "cloudinary_cloud_name": "nube-prueba",
        "cloudinary_api_key": "1234567890",
        "cloudinary_api_secret": SECRET,
        "photo_uploads_enabled": True,
    }
    # _env_file=None: la prueba no lee el backend/.env de quien la corre.
    return Settings(_env_file=None, **{**values, **overrides})


@pytest.fixture
def ask() -> Callable[..., Any]:
    def post(
        *, user: CurrentUser | None = ACCOUNT, config: Settings | None = None, body: Any = None
    ) -> Any:
        if user is not None:
            api.dependency_overrides[current_user] = lambda: user
        api.dependency_overrides[get_settings] = lambda: config or settings()
        api.dependency_overrides[get_now] = lambda: NOW
        try:
            return TestClient(api).post("/reports/upload-signature", json=body)
        finally:
            api.dependency_overrides.clear()

    return post


def error_code(response: Any) -> str:
    return response.json()["error"]["code"]


def test_an_account_gets_a_signature_for_its_own_folder(ask: Callable[..., Any]) -> None:
    response = ask()

    assert response.status_code == 200
    body = response.json()
    assert body["cloudName"] == "nube-prueba"
    assert body["apiKey"] == "1234567890"
    assert body["uploadUrl"] == "https://api.cloudinary.com/v1_1/nube-prueba/image/upload"
    assert body["folder"] == "reports/cuenta-1"
    assert body["timestamp"] == int(NOW.timestamp())
    assert body["allowedFormats"] == "jpg,png,webp"
    # Firma de Cloudinary: SHA-1 de los parámetros en orden alfabético más el secret.
    signed = f"allowed_formats=jpg,png,webp&folder=reports/cuenta-1&timestamp={int(NOW.timestamp())}"
    assert body["signature"] == hashlib.sha1(f"{signed}{SECRET}".encode()).hexdigest()
    assert SECRET not in response.text
    assert body["publicId"] is None
    assert body["uploadPreset"] is None


def test_with_the_report_id_the_photo_is_named_after_the_report(ask: Callable[..., Any]) -> None:
    # Reintentar la subida reemplaza la misma foto, y borrar el reporte sabe cuál borrar.
    config = settings(cloudinary_upload_preset="reportes-firmados")
    response = ask(config=config, body={"reportId": "abcdEFGH1234"})

    assert response.status_code == 200
    body = response.json()
    assert body["publicId"] == "reports/cuenta-1/abcdEFGH1234"
    assert body["uploadPreset"] == "reportes-firmados"
    signed = (
        f"allowed_formats=jpg,png,webp&public_id=reports/cuenta-1/abcdEFGH1234"
        f"&timestamp={int(NOW.timestamp())}&upload_preset=reportes-firmados"
    )
    assert body["signature"] == hashlib.sha1(f"{signed}{SECRET}".encode()).hexdigest()


@pytest.mark.parametrize("body", [{"reportId": "../otro/foto"}, {"reportId": "abcdEFGH1234", "uid": "x"}])
def test_a_report_id_outside_the_pattern_is_a_422(ask: Callable[..., Any], body: dict[str, str]) -> None:
    assert ask(body=body).status_code == 422


def test_photos_are_off_by_default_even_with_the_keys_set(
    ask: Callable[..., Any], monkeypatch: pytest.MonkeyPatch
) -> None:
    monkeypatch.delenv("PHOTO_UPLOADS_ENABLED", raising=False)
    default = settings()
    default_off = Settings(
        _env_file=None,
        cloudinary_cloud_name=default.cloudinary_cloud_name,
        cloudinary_api_key=default.cloudinary_api_key,
        cloudinary_api_secret=default.cloudinary_api_secret,
    )
    assert default_off.photo_uploads_enabled is False

    response = ask(config=default_off)

    assert (response.status_code, error_code(response)) == (503, "photo_uploads_disabled")


def test_a_guest_cannot_get_a_signature(ask: Callable[..., Any]) -> None:
    response = ask(user=GUEST)

    assert (response.status_code, error_code(response)) == (403, "account_required")


def test_an_unverified_account_cannot_get_a_signature(ask: Callable[..., Any]) -> None:
    response = ask(user=UNVERIFIED)

    assert (response.status_code, error_code(response)) == (403, "email_not_verified")


@pytest.mark.parametrize("missing", ["cloudinary_cloud_name", "cloudinary_api_key", "cloudinary_api_secret"])
def test_without_cloudinary_configured_it_answers_503(ask: Callable[..., Any], missing: str) -> None:
    response = ask(config=settings(**{missing: ""}))

    assert (response.status_code, error_code(response)) == (503, "photo_uploads_unconfigured")


def test_without_a_token_it_answers_401(ask: Callable[..., Any]) -> None:
    response = ask(user=None)

    assert (response.status_code, error_code(response)) == (401, "missing_token")
