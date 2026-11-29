"""GET /reports/all: todos los reportes, con cualquier estado, sin nada que identifique a quien los hizo."""

from __future__ import annotations

from collections.abc import Callable
from datetime import UTC, datetime
from typing import Any

import pytest
from fastapi.testclient import TestClient

from app.auth.firebase_auth import CurrentUser, current_user
from app.dependencies import get_report_service
from app.main import app as api
from app.services.reports import MAX_SCAN, ReportService, public_id

GUEST = CurrentUser(uid="invitado-1", role="user", is_anonymous=True)


def doc(
    uid: str, status: str, day: int, *, sector: str = "A1", **extra: Any
) -> dict[str, Any]:
    return {
        "uid": uid,
        "anonymous": False,
        "category": "trash",
        "sectorId": sector,
        "description": f"Reporte del día {day}",
        "photoUrl": f"https://res.cloudinary.com/nube/image/upload/reports/{uid}/foto.jpg",
        "status": status,
        "createdAt": datetime(2026, 11, day, 10, tzinfo=UTC),
        "clientCreatedAt": None,
        **extra,
    }


class MemoryReportStore:
    def __init__(self, reports: dict[str, dict[str, Any]]) -> None:
        self.reports = reports
        self.max_docs: int | None = None

    def list_reports(
        self, *, sector_id: str | None, max_docs: int
    ) -> list[tuple[str, dict[str, Any]]]:
        self.max_docs = max_docs
        return [
            (doc_id, data)
            for doc_id, data in self.reports.items()
            if sector_id is None or data.get("sectorId") == sector_id
        ][:max_docs]


@pytest.fixture
def store() -> MemoryReportStore:
    return MemoryReportStore(
        {
            "ana_r1": doc("ana", "approved", 20),
            "ana_r2": doc("ana", "received", 21),
            "beto_r1": doc("beto", "resolved", 22, sector="B2"),
            "beto_r2": doc("beto", "rejected", 23),
            "beto_r3": doc("beto", "in_review", 24),
            "carla_r1": doc("carla", "approved", 19, sector="B2"),
        }
    )


@pytest.fixture
def get(store: MemoryReportStore) -> Callable[..., Any]:
    def send(
        params: dict[str, Any] | None = None, *, user: CurrentUser | None = GUEST
    ) -> Any:
        if user is not None:
            api.dependency_overrides[current_user] = lambda: user
        api.dependency_overrides[get_report_service] = lambda: ReportService(store)
        try:
            return TestClient(api).get("/reports/all", params=params or {})
        finally:
            api.dependency_overrides.clear()

    return send


def test_lists_every_report_whatever_its_status_newest_first(
    get: Callable[..., Any],
) -> None:
    response = get()

    assert response.status_code == 200
    reports = response.json()["reports"]
    assert [r["status"] for r in reports] == [
        "in_review",
        "rejected",
        "resolved",
        "received",
        "approved",
        "approved",
    ]
    assert reports[0]["description"] == "Reporte del día 24"


def test_nothing_identifies_who_reported(get: Callable[..., Any]) -> None:
    response = get()

    report = response.json()["reports"][0]
    assert set(report) == {
        "id",
        "category",
        "sectorId",
        "description",
        "status",
        "createdAt",
    }
    # Ni el uid ni el ID del documento ({uid}_{id}) aparecen en ninguna parte.
    for secret in ("ana", "beto", "carla", "photoUrl", "res.cloudinary.com"):
        assert secret not in response.text
    assert report["id"] == public_id("beto_r3")


def test_the_public_id_is_stable(get: Callable[..., Any]) -> None:
    assert get().json()["reports"][0]["id"] == get().json()["reports"][0]["id"]


def test_filters_by_sector(get: Callable[..., Any]) -> None:
    reports = get({"sectorId": "B2"}).json()["reports"]

    assert [r["sectorId"] for r in reports] == ["B2", "B2"]
    assert [r["status"] for r in reports] == ["resolved", "approved"]


def test_limit_keeps_the_newest(get: Callable[..., Any]) -> None:
    reports = get({"limit": 1}).json()["reports"]

    assert [r["description"] for r in reports] == ["Reporte del día 24"]


@pytest.mark.parametrize("params", [{"limit": 0}, {"limit": 101}, {"sectorId": ""}])
def test_rejects_invalid_params(
    get: Callable[..., Any], params: dict[str, Any]
) -> None:
    response = get(params)

    assert response.status_code == 422
    assert response.json()["error"]["code"] == "invalid_request"


def test_requires_a_session(get: Callable[..., Any]) -> None:
    assert get(user=None).status_code == 401


def test_reads_at_most_the_scan_cap(
    get: Callable[..., Any], store: MemoryReportStore
) -> None:
    get()

    assert store.max_docs == MAX_SCAN


def test_skips_a_document_it_cannot_read(
    get: Callable[..., Any], store: MemoryReportStore
) -> None:
    store.reports["dana_r1"] = doc("dana", "approved", 25, category="algo-raro")
    store.reports["dana_r2"] = {"status": "approved"}  # sin datos

    reports = get().json()["reports"]

    assert len(reports) == 6
    assert "Reporte del día 25" not in [r["description"] for r in reports]


def test_empty_when_there_are_no_reports(
    get: Callable[..., Any], store: MemoryReportStore
) -> None:
    store.reports.clear()

    assert get().json() == {"reports": []}
