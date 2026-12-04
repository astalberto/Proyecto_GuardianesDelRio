"""POST /reports/new (RF-07): crea un reporte `received`; el uid y el estado los pone el servidor."""

from __future__ import annotations

from collections.abc import Callable
from datetime import UTC, datetime
from typing import Any

import pytest
from fastapi.testclient import TestClient

from app.auth.firebase_auth import CurrentUser, current_user
from app.config import Settings, get_settings
from app.dependencies import get_now, get_report_service
from app.main import app as api
from app.services.reports import ReportService

NOW = datetime(2026, 11, 22, 10, 0, tzinfo=UTC)
ACCOUNT = CurrentUser(uid="cuenta-1", role="user", is_anonymous=False, email_verified=True, provider="password")
UNVERIFIED = CurrentUser(uid="cuenta-2", role="user", is_anonymous=False, provider="password")
GUEST = CurrentUser(uid="invitado-1", role="user", is_anonymous=True, provider="anonymous")
PHOTO = "https://res.cloudinary.com/nube-prueba/image/upload/v1/reports/cuenta-1/foto.jpg"


class MemoryReportStore:
    def __init__(self, sectors: set[str]) -> None:
        self.sectors = sectors
        self.reports: dict[str, dict[str, Any]] = {}

    def sector_exists(self, sector_id: str) -> bool:
        return sector_id in self.sectors

    def create_once(self, report_id: str, data: dict[str, Any]) -> dict[str, Any] | None:
        if report_id in self.reports:
            return dict(self.reports[report_id])
        self.reports[report_id] = data
        return None


@pytest.fixture
def store() -> MemoryReportStore:
    return MemoryReportStore({"A1", "B2"})


@pytest.fixture
def post(store: MemoryReportStore) -> Callable[..., Any]:
    def send(body: dict[str, Any], *, user: CurrentUser | None = ACCOUNT, photos: bool = False) -> Any:
        if user is not None:
            api.dependency_overrides[current_user] = lambda: user
        config = Settings(_env_file=None, photo_uploads_enabled=photos, cloudinary_cloud_name="nube-prueba")
        api.dependency_overrides[get_settings] = lambda: config
        api.dependency_overrides[get_now] = lambda: NOW
        api.dependency_overrides[get_report_service] = lambda: ReportService(store)
        try:
            return TestClient(api).post("/reports/new", json={"id": "cliente-0001", **body})
        finally:
            api.dependency_overrides.clear()

    return send


def error_code(response: Any) -> str:
    return response.json()["error"]["code"]


def test_creates_a_received_report(post: Callable[..., Any], store: MemoryReportStore) -> None:
    response = post({"category": "trash", "sectorId": "A1", "description": "  Bolsas junto al puente. "})

    assert response.status_code == 201
    body = response.json()
    assert body["id"] == "cuenta-1_cliente-0001"
    assert body["uid"] == "cuenta-1"
    assert body["anonymous"] is False
    assert body["status"] == "received"
    assert body["description"] == "Bolsas junto al puente."
    assert body["createdAt"].startswith("2026-11-22T10:00:00")
    assert store.reports["cuenta-1_cliente-0001"]["status"] == "received"
    # El historial arranca en "Recibido", con la hora del servidor (ADR-0034).
    assert [step["status"] for step in body["history"]] == ["received"]
    assert body["history"][0]["at"].startswith("2026-11-22T10:00:00")


def test_a_guest_cannot_report(post: Callable[..., Any], store: MemoryReportStore) -> None:
    # ADR-0026: un invitado solo lee contenido.
    response = post({"category": "smell", "sectorId": "B2"}, user=GUEST)

    assert (response.status_code, error_code(response)) == (403, "account_required")
    assert store.reports == {}


def test_an_unverified_account_cannot_report(post: Callable[..., Any], store: MemoryReportStore) -> None:
    # Reportar exige el correo verificado, para frenar el spam (ADR-0026, decisión 4).
    response = post({"category": "smell", "sectorId": "B2"}, user=UNVERIFIED)

    assert (response.status_code, error_code(response)) == (403, "email_not_verified")
    assert store.reports == {}


def test_requires_a_session(post: Callable[..., Any], store: MemoryReportStore) -> None:
    response = post({"category": "trash", "sectorId": "A1"}, user=None)

    assert response.status_code == 401
    assert store.reports == {}


@pytest.mark.parametrize("field", ["uid", "status", "createdAt"])
def test_the_client_cannot_set_server_fields(post: Callable[..., Any], field: str) -> None:
    response = post({"category": "trash", "sectorId": "A1", field: "x"})

    assert response.status_code == 422
    assert error_code(response) == "invalid_request"


def test_rejects_an_unknown_sector(post: Callable[..., Any], store: MemoryReportStore) -> None:
    response = post({"category": "trash", "sectorId": "Z9"})

    assert response.status_code == 422
    assert error_code(response) == "unknown_sector"
    assert store.reports == {}


def test_rejects_a_long_description(post: Callable[..., Any]) -> None:
    response = post({"category": "trash", "sectorId": "A1", "description": "a" * 501})

    assert response.status_code == 422


def test_no_photo_while_uploads_are_off(post: Callable[..., Any]) -> None:
    response = post({"category": "trash", "sectorId": "A1", "photoUrl": PHOTO})

    assert response.status_code == 422
    assert error_code(response) == "photo_uploads_disabled"


def test_with_uploads_on_a_photo_is_required_except_for_smell(post: Callable[..., Any]) -> None:
    assert error_code(post({"category": "trash", "sectorId": "A1"}, photos=True)) == "photo_required"
    assert post({"id": "cliente-0002", "category": "smell", "sectorId": "A1"}, photos=True).status_code == 201
    assert post({"id": "cliente-0003", "category": "trash", "sectorId": "A1", "photoUrl": PHOTO}, photos=True).status_code == 201


def test_rejects_a_photo_from_another_folder(post: Callable[..., Any]) -> None:
    other = "https://res.cloudinary.com/nube-prueba/image/upload/v1/reports/otro/foto.jpg"

    response = post({"category": "trash", "sectorId": "A1", "photoUrl": other}, photos=True)

    assert error_code(response) == "invalid_photo"


def test_a_resend_returns_the_saved_report(post: Callable[..., Any], store: MemoryReportStore) -> None:
    first = post({"category": "trash", "sectorId": "A1", "description": "Primero"})
    again = post({"category": "trash", "sectorId": "A1", "description": "Primero"})

    assert first.status_code == 201
    assert again.status_code == 200
    assert again.json() == first.json()
    assert len(store.reports) == 1


def test_the_same_client_id_from_two_users_does_not_collide(
    post: Callable[..., Any], store: MemoryReportStore
) -> None:
    post({"category": "trash", "sectorId": "A1"})
    other = CurrentUser(uid="cuenta-3", role="user", is_anonymous=False, email_verified=True)
    response = post({"category": "smell", "sectorId": "B2"}, user=other)

    assert response.status_code == 201
    assert response.json()["id"] == "cuenta-3_cliente-0001"
    assert len(store.reports) == 2


def test_rejects_an_invalid_client_id(post: Callable[..., Any]) -> None:
    response = post({"category": "trash", "sectorId": "A1", "id": "../otro"})

    assert response.status_code == 422
