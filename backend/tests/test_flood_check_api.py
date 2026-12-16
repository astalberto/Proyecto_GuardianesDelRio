"""POST /notify/flood-check: la clave del cron y la respuesta con cada tramo (ADR-0031)."""

from __future__ import annotations

from collections.abc import Callable, Iterator
from typing import Any

import pytest
from fastapi.testclient import TestClient
from test_flood_watch import (
    NOW,
    FakeProvider,
    MemoryAlertStore,
    MemoryFlowStore,
    RecordingMessenger,
    config,
)

from app.config import Settings, get_settings
from app.dependencies import get_flood_watch_service, get_now
from app.main import app as api
from app.services.flood_watch import FloodWatchService

KEY = "clave-de-prueba"


@pytest.fixture
def post() -> Iterator[Callable[..., Any]]:
    store = MemoryAlertStore(config())
    service = FloodWatchService(
        FakeProvider({620783441: 40.0}), store, RecordingMessenger(), flows=MemoryFlowStore()
    )
    api.dependency_overrides[get_flood_watch_service] = lambda: service
    api.dependency_overrides[get_now] = lambda: NOW

    def send(*, configured: str = KEY, header: str | None = KEY) -> Any:
        api.dependency_overrides[get_settings] = lambda: Settings(cron_key=configured)
        headers = {"X-Cron-Key": header} if header is not None else {}
        return TestClient(api).post("/notify/flood-check", headers=headers)

    yield send
    api.dependency_overrides.clear()


def error_code(response: Any) -> str:
    return response.json()["error"]["code"]


def test_without_a_configured_key_the_route_is_off(post: Callable[..., Any]) -> None:
    response = post(configured="")
    assert response.status_code == 503
    assert error_code(response) == "cron_not_configured"


@pytest.mark.parametrize("header", [None, "", "otra-clave"])
def test_a_missing_or_wrong_key_is_rejected(post: Callable[..., Any], header: str | None) -> None:
    response = post(header=header)
    assert response.status_code == 401
    assert error_code(response) == "invalid_cron_key"


def test_returns_what_happened_with_each_reach(post: Callable[..., Any]) -> None:
    response = post()
    assert response.status_code == 200
    body = response.json()
    assert body["enabled"] is True and body["dryRun"] is False
    assert (body["checked"], body["created"], body["resent"], body["skipped"], body["failed"]) == (1, 1, 0, 0, 0)
    (reach,) = body["reaches"]
    assert reach["reachId"] == "malacatos-centro"
    assert reach["level"] == "warning"
    assert reach["alertId"] == "20261203_malacatos-centro_warning"
    assert reach["peakFlow"] == 40.0
    assert reach["flowSaved"] is True


def test_calling_twice_is_idempotent(post: Callable[..., Any]) -> None:
    post()
    body = post().json()
    assert (body["created"], body["skipped"]) == (0, 1)
