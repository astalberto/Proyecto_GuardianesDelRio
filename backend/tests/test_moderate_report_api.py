"""PATCH /admin/reports/{id}: moderar un reporte y registrar `report_approved` (ADR-0030).

El acceso (401 sin token, 403 sin rol admin) está en `test_admin_management_api.py`.
"""

from __future__ import annotations

from collections.abc import Callable, Iterator
from datetime import UTC, datetime
from typing import Any

import pytest
from fakes import MemoryProgressStore, golden_cases
from fastapi.testclient import TestClient

from app.auth.firebase_auth import CurrentUser, current_user
from app.dependencies import get_now, get_progress_service, get_report_service
from app.main import app as api
from app.schemas.reports import ReportStatus
from app.services.progress import ProgressService
from app.services.reports import ReportService

RULES = golden_cases()["rules"]
NOW = datetime(2026, 12, 3, 15, 0, tzinfo=UTC)
CREATED = datetime(2026, 12, 1, 15, 0, tzinfo=UTC)
ADMIN = CurrentUser(uid="admin-1", role="admin", is_anonymous=False, email_verified=True)
AUTHOR = "cuenta-1"
REPORT_ID = f"{AUTHOR}_telefono_0001"  # el id del teléfono también puede llevar «_»
EVENT_ID = f"{AUTHOR}_telefono_0001_report_approved"


class MemoryReportStore:
    def __init__(self, reports: dict[str, dict[str, Any]]) -> None:
        self.reports = reports
        self.updates: list[tuple[str, dict[str, Any]]] = []
        self.public: dict[str, dict[str, Any]] = {}

    def get(self, report_id: str) -> dict[str, Any] | None:
        found = self.reports.get(report_id)
        return dict(found) if found is not None else None

    def update(self, report_id: str, fields: dict[str, Any]) -> None:
        self.updates.append((report_id, dict(fields)))
        self.reports[report_id].update(fields)

    def publish(self, public_id: str, data: dict[str, Any]) -> None:
        self.public[public_id] = dict(data)

    def unpublish(self, public_id: str) -> None:
        self.public.pop(public_id, None)


class RecordingNotifier:
    def __init__(self, *, fails: bool = False) -> None:
        self.calls: list[tuple[str, str, str]] = []
        self.fails = fails

    def status_changed(self, *, uid: str, report_id: str, status: Any) -> None:
        if self.fails:
            raise RuntimeError("FCM no respondió")
        self.calls.append((uid, report_id, str(status)))


def report(uid: str = AUTHOR, *, anonymous: bool = False, status: str = "received") -> dict[str, Any]:
    return {
        "uid": uid,
        "anonymous": anonymous,
        "category": "trash",
        "sectorId": "A1",
        "description": "Bolsas en la orilla",
        "status": status,
        "createdAt": CREATED,
    }


@pytest.fixture
def reports() -> MemoryReportStore:
    return MemoryReportStore(
        {
            REPORT_ID: report(),
            "invitado-1_r-0002": report("invitado-1", anonymous=True),
        }
    )


@pytest.fixture
def progress() -> MemoryProgressStore:
    return MemoryProgressStore(RULES)


@pytest.fixture
def notifier() -> RecordingNotifier:
    return RecordingNotifier()


@pytest.fixture
def patch(
    reports: MemoryReportStore, progress: MemoryProgressStore, notifier: RecordingNotifier
) -> Iterator[Callable[..., Any]]:
    service = ProgressService(progress)
    api.dependency_overrides[get_report_service] = lambda: ReportService(reports, service, notifier)
    api.dependency_overrides[get_progress_service] = lambda: service
    api.dependency_overrides[current_user] = lambda: ADMIN
    api.dependency_overrides[get_now] = lambda: NOW

    def send(report_id: str, body: Any) -> Any:
        return TestClient(api).patch(f"/admin/reports/{report_id}", json=body)

    yield send
    api.dependency_overrides.clear()


def error_code(response: Any) -> str:
    return response.json()["error"]["code"]


def approved_events(progress: MemoryProgressStore) -> list[str]:
    return [event_id for event_id, event in progress.events.items() if event["type"] == "report_approved"]


def test_changes_the_status_with_who_and_when(patch: Callable[..., Any], reports: MemoryReportStore) -> None:
    response = patch(REPORT_ID, {"status": "in_review"})

    assert response.status_code == 200, response.text
    body = response.json()
    assert (body["id"], body["status"], body["moderatedBy"]) == (REPORT_ID, "in_review", "admin-1")
    assert datetime.fromisoformat(body["moderatedAt"]) == NOW
    assert body["description"] == "Bolsas en la orilla"  # devuelve el reporte completo
    saved = reports.reports[REPORT_ID]
    assert (saved["status"], saved["moderatedBy"], saved["moderatedAt"]) == ("in_review", "admin-1", NOW)


@pytest.mark.parametrize("status", ["in_review", "resolved", "rejected"])
def test_other_statuses_emit_no_event(
    patch: Callable[..., Any], progress: MemoryProgressStore, status: str
) -> None:
    assert patch(REPORT_ID, {"status": status}).status_code == 200
    assert progress.events == {}


def test_the_same_status_rewrites_nothing(patch: Callable[..., Any], reports: MemoryReportStore) -> None:
    reports.reports[REPORT_ID].update(status="rejected", moderatedBy="admin-0", moderatedAt=CREATED)

    response = patch(REPORT_ID, {"status": "rejected"})

    assert response.status_code == 200
    assert response.json()["moderatedBy"] == "admin-0"
    assert reports.updates == []


def test_an_unknown_report_is_404(patch: Callable[..., Any]) -> None:
    response = patch(f"{AUTHOR}_no-existe", {"status": "approved"})

    assert (response.status_code, error_code(response)) == (404, "report_not_found")


@pytest.mark.parametrize(
    "body",
    [
        {"status": "received"},  # un reporte no vuelve a "Recibido"
        {"status": "publicado"},
        {},
        {"status": "approved", "moderatedBy": "otro"},  # quién y cuándo los pone el servidor
    ],
    ids=["received", "desconocido", "vacio", "campo-de-mas"],
)
def test_rejects_an_invalid_body(
    patch: Callable[..., Any], reports: MemoryReportStore, body: dict[str, Any]
) -> None:
    assert patch(REPORT_ID, body).status_code == 422
    assert reports.updates == []


def test_approving_records_report_approved_for_the_author(
    patch: Callable[..., Any], progress: MemoryProgressStore
) -> None:
    response = patch(REPORT_ID, {"status": "approved"})

    assert response.status_code == 200
    assert approved_events(progress) == [EVENT_ID]
    event = progress.events[EVENT_ID]
    assert (event["uid"], event["refId"], event["source"]) == (AUTHOR, "telefono_0001", "server")
    assert AUTHOR in progress.progress  # el progreso que se recalcula es el del autor
    assert "admin-1" not in progress.progress


def test_approving_twice_counts_once(patch: Callable[..., Any], progress: MemoryProgressStore) -> None:
    patch(REPORT_ID, {"status": "approved"})
    again = patch(REPORT_ID, {"status": "approved"})

    assert again.status_code == 200
    assert approved_events(progress) == [EVENT_ID]


def test_approve_reject_approve_counts_once(patch: Callable[..., Any], progress: MemoryProgressStore) -> None:
    for status in ("approved", "rejected", "approved"):
        assert patch(REPORT_ID, {"status": status}).status_code == 200

    assert approved_events(progress) == [EVENT_ID]


def test_approving_does_not_advance_the_authors_streak(
    patch: Callable[..., Any], progress: MemoryProgressStore
) -> None:
    patch(REPORT_ID, {"status": "approved"})

    assert progress.progress[AUTHOR]["streakDays"] == 0


def test_a_guest_report_is_approved_without_an_event(
    patch: Callable[..., Any], progress: MemoryProgressStore
) -> None:
    response = patch("invitado-1_r-0002", {"status": "approved"})

    assert (response.status_code, response.json()["status"]) == (200, "approved")
    assert progress.events == {}


def test_without_rules_it_is_503_and_a_retry_repairs_the_event(
    patch: Callable[..., Any], reports: MemoryReportStore, progress: MemoryProgressStore
) -> None:
    progress.rules = None

    failed = patch(REPORT_ID, {"status": "approved"})

    assert (failed.status_code, error_code(failed)) == (503, "rules_unavailable")
    assert reports.reports[REPORT_ID]["status"] == "approved"  # el estado ya quedó guardado
    assert progress.events == {}

    progress.rules = RULES
    retried = patch(REPORT_ID, {"status": "approved"})

    assert retried.status_code == 200
    assert approved_events(progress) == [EVENT_ID]
    assert len(reports.updates) == 1  # el reintento no reescribe el estado


def test_the_app_still_cannot_send_report_approved(progress: MemoryProgressStore) -> None:
    author = CurrentUser(uid=AUTHOR, role="user", is_anonymous=False, email_verified=True)
    api.dependency_overrides[get_progress_service] = lambda: ProgressService(progress)
    api.dependency_overrides[current_user] = lambda: author
    api.dependency_overrides[get_now] = lambda: NOW
    try:
        response = TestClient(api).post(
            "/events", json={"id": EVENT_ID, "type": "report_approved", "refId": "telefono_0001"}
        )
    finally:
        api.dependency_overrides.clear()

    assert response.status_code == 422
    assert progress.events == {}


def test_each_change_adds_a_dated_step_to_the_history(
    patch: Callable[..., Any], reports: MemoryReportStore
) -> None:
    reports.reports[REPORT_ID]["history"] = [{"status": "received", "at": CREATED}]

    patch(REPORT_ID, {"status": "in_review"})
    response = patch(REPORT_ID, {"status": "approved"})

    history = response.json()["history"]
    assert [step["status"] for step in history] == ["received", "in_review", "approved"]
    assert datetime.fromisoformat(history[-1]["at"]) == NOW
    assert all("moderatedBy" not in step for step in history)  # lo lee el autor


def test_a_report_without_history_starts_it_at_the_first_change(
    patch: Callable[..., Any], reports: MemoryReportStore
) -> None:
    response = patch(REPORT_ID, {"status": "rejected"})

    assert [step["status"] for step in response.json()["history"]] == ["rejected"]


def test_the_author_is_notified_only_when_the_status_changes(
    patch: Callable[..., Any], notifier: RecordingNotifier
) -> None:
    patch(REPORT_ID, {"status": "approved"})
    patch(REPORT_ID, {"status": "approved"})  # el mismo estado: no avisa otra vez

    assert notifier.calls == [(AUTHOR, "telefono_0001", "approved")]


def test_a_guest_report_is_not_notified(patch: Callable[..., Any], notifier: RecordingNotifier) -> None:
    assert patch("invitado-1_r-0002", {"status": "approved"}).status_code == 200
    assert notifier.calls == []


def test_a_failed_push_does_not_undo_the_moderation(
    reports: MemoryReportStore, progress: MemoryProgressStore
) -> None:
    service = ReportService(reports, ProgressService(progress), RecordingNotifier(fails=True))

    moderated = service.moderate(REPORT_ID, status=ReportStatus.REJECTED, admin_uid="admin-1", now=NOW)

    assert moderated.status is ReportStatus.REJECTED
    assert reports.reports[REPORT_ID]["status"] == "rejected"


def test_approving_publishes_only_what_the_map_needs(
    patch: Callable[..., Any], reports: MemoryReportStore
) -> None:
    patch(REPORT_ID, {"status": "approved"})

    (public_id, public), = reports.public.items()
    assert public == {"category": "trash", "sectorId": "A1", "status": "approved", "updatedAt": NOW}
    assert AUTHOR not in public_id  # el ID público no lleva el uid (regla 7)
    assert reports.reports[REPORT_ID]["publicId"] == public_id


def test_resolving_keeps_it_on_the_map_and_rejecting_removes_it(
    patch: Callable[..., Any], reports: MemoryReportStore
) -> None:
    patch(REPORT_ID, {"status": "approved"})
    public_id = reports.reports[REPORT_ID]["publicId"]

    patch(REPORT_ID, {"status": "resolved"})
    assert reports.public[public_id]["status"] == "resolved"
    assert reports.reports[REPORT_ID]["publicId"] == public_id  # el mismo punto del mapa

    patch(REPORT_ID, {"status": "rejected"})
    assert reports.public == {}


@pytest.mark.parametrize("status", ["in_review", "rejected"])
def test_a_report_never_approved_is_not_published(
    patch: Callable[..., Any], reports: MemoryReportStore, status: str
) -> None:
    patch(REPORT_ID, {"status": status})

    assert reports.public == {}
    assert "publicId" not in reports.reports[REPORT_ID]
