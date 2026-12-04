"""Perfil de administrador: usuarios, reportes y juegos bajo `/admin` (solo rol `admin`)."""

from __future__ import annotations

import copy
from collections.abc import Callable, Iterator
from datetime import UTC, datetime
from typing import Any

import pytest
from fakes import MemoryAccountAuth, MemoryAccountStore
from fastapi.testclient import TestClient

from app.auth.firebase_auth import CurrentUser, current_user
from app.dependencies import (
    get_account_service,
    get_content_admin_service,
    get_report_service,
)
from app.main import app as api
from app.services.accounts import AccountService
from app.services.content_admin import ContentAdminService
from app.services.reports import ReportService

ADMIN = CurrentUser(
    uid="admin-1", role="admin", is_anonymous=False, email_verified=True
)
USER = CurrentUser(uid="cuenta-1", role="user", is_anonymous=False, email_verified=True)
GUEST = CurrentUser(uid="invitado-1", role="user", is_anonymous=True)


def day(n: int) -> datetime:
    return datetime(2026, 11, n, 10, tzinfo=UTC)


class MemoryReportStore:
    def __init__(self, reports: dict[str, dict[str, Any]]) -> None:
        self.reports = reports

    def list_reports(
        self, *, sector_id: str | None, max_docs: int
    ) -> list[tuple[str, dict[str, Any]]]:
        return [
            (doc_id, dict(data))
            for doc_id, data in self.reports.items()
            if sector_id is None or data["sectorId"] == sector_id
        ][:max_docs]

    def get(self, report_id: str) -> dict[str, Any] | None:
        return self.reports.get(report_id)

    def delete(self, report_id: str) -> bool:
        return self.reports.pop(report_id, None) is not None


class MemoryContentStore:
    def __init__(self) -> None:
        self.lessons = {
            "leccion-b": {"title": "Lección B", "order": 2},
            "leccion-a": {"title": "Lección A", "order": 1},
        }
        self.questions = {
            "leccion-a": {
                "q1": {
                    "type": "multiple_choice",
                    "text": "¿Qué río pasa por La Tebaida?",
                    "options": ["Zamora", "Malacatos", "Jipiro"],
                    "correctIndex": 1,
                    "tags": ["A3"],
                }
            },
            "leccion-b": {},
        }
        self.games = {
            "B4": {
                "activities": [{"id": "B4-quiz", "type": "quiz", "title": "Trivia B4"}]
            },
            "A5": {
                "activities": [
                    {
                        "id": "A5-wordsearch",
                        "type": "word_search",
                        "title": "Sopa de letras",
                    },
                    {
                        "id": "A5-maze",
                        "type": "maze",
                        "title": "Laberinto",
                        "enabled": False,
                    },
                ]
            },
        }

    def list_lessons(self) -> list[tuple[str, dict[str, Any]]]:
        return list(self.lessons.items())

    def list_questions(self, lesson_id: str) -> list[tuple[str, dict[str, Any]]]:
        return list(self.questions.get(lesson_id, {}).items())

    def update_question(
        self,
        lesson_id: str,
        question_id: str,
        change: Callable[[dict[str, Any]], dict[str, Any]],
    ) -> dict[str, Any] | None:
        current = self.questions.get(lesson_id, {}).get(question_id)
        if current is None:
            return None
        updated = change(copy.deepcopy(current))  # si lanza, no se guarda nada
        self.questions[lesson_id][question_id] = updated
        return updated

    def list_games(self) -> list[tuple[str, dict[str, Any]]]:
        return list(self.games.items())

    def set_activity_enabled(
        self, game_id: str, activity_id: str, enabled: bool
    ) -> bool:
        for activity in self.games.get(game_id, {}).get("activities", []):
            if activity["id"] == activity_id:
                activity["enabled"] = enabled
                return True
        return False


@pytest.fixture
def accounts() -> MemoryAccountStore:
    store = MemoryAccountStore()
    store.users["cuenta-1"] = {
        "alias": "Nube",
        "role": "user",
        "provider": "password",
        "createdAt": day(20),
    }
    store.users["admin-1"] = {
        "alias": "Jefa",
        "role": "admin",
        "provider": "google.com",
        "createdAt": day(18),
    }
    store.users["cuenta-2"] = {
        "alias": "Río",
        "role": "user",
        "provider": "password",
        "createdAt": day(22),
    }
    store.reports["cuenta-1_r1"] = {"uid": "cuenta-1"}
    store.progress["cuenta-1"] = {"totalPoints": 10}
    return store


@pytest.fixture
def auth() -> MemoryAccountAuth:
    return MemoryAccountAuth({"admin-1", "cuenta-1", "cuenta-2"})


@pytest.fixture
def reports() -> MemoryReportStore:
    base = {
        "anonymous": False,
        "category": "trash",
        "description": None,
        "photoUrl": None,
    }
    return MemoryReportStore(
        {
            "cuenta-1_r1": {
                **base,
                "uid": "cuenta-1",
                "sectorId": "A1",
                "status": "received",
                "createdAt": day(20),
            },
            "cuenta-2_r1": {
                **base,
                "uid": "cuenta-2",
                "sectorId": "B2",
                "status": "approved",
                "createdAt": day(22),
            },
            "cuenta-2_r2": {
                **base,
                "uid": "cuenta-2",
                "sectorId": "A1",
                "status": "rejected",
                "createdAt": day(21),
            },
        }
    )


@pytest.fixture
def content() -> MemoryContentStore:
    return MemoryContentStore()


@pytest.fixture
def call(
    accounts: MemoryAccountStore,
    auth: MemoryAccountAuth,
    reports: MemoryReportStore,
    content: MemoryContentStore,
) -> Iterator[Callable[..., Any]]:
    api.dependency_overrides[get_account_service] = lambda: AccountService(
        accounts, auth
    )
    api.dependency_overrides[get_report_service] = lambda: ReportService(reports)
    api.dependency_overrides[get_content_admin_service] = lambda: ContentAdminService(
        content
    )

    def send(
        method: str, path: str, *, user: CurrentUser | None = ADMIN, **kwargs: Any
    ) -> Any:
        if user is None:
            api.dependency_overrides.pop(current_user, None)
        else:
            api.dependency_overrides[current_user] = lambda: user
        return TestClient(api).request(method, path, **kwargs)

    yield send
    api.dependency_overrides.clear()


def error_code(response: Any) -> str:
    return response.json()["error"]["code"]


ROUTES = [
    ("GET", "/admin/users", None),
    ("DELETE", "/admin/users/cuenta-2", None),
    ("GET", "/admin/reports", None),
    ("DELETE", "/admin/reports/cuenta-2_r1", None),
    ("PATCH", "/admin/reports/cuenta-2_r1", {"status": "approved"}),
    ("GET", "/admin/quizzes", None),
    ("PATCH", "/admin/quizzes/leccion-a/questions/q1", {"text": "Otra"}),
    ("GET", "/admin/games", None),
    ("PATCH", "/admin/games/activities/A5-maze", {"enabled": True}),
]


@pytest.mark.parametrize(("method", "path", "body"), ROUTES)
@pytest.mark.parametrize("caller", [USER, GUEST], ids=["user", "invitado"])
def test_only_an_admin_gets_in(
    call: Callable[..., Any], method: str, path: str, body: Any, caller: CurrentUser
) -> None:
    response = call(method, path, user=caller, json=body)

    assert (response.status_code, error_code(response)) == (403, "forbidden")


@pytest.mark.parametrize(("method", "path", "body"), ROUTES)
def test_without_a_token_it_is_401(
    call: Callable[..., Any], method: str, path: str, body: Any
) -> None:
    assert call(method, path, user=None, json=body).status_code == 401


# --- Usuarios ----------------------------------------------------------------------


def test_lists_every_account_newest_first_without_email(
    call: Callable[..., Any],
) -> None:
    response = call("GET", "/admin/users")

    assert response.status_code == 200
    users = response.json()["users"]
    assert [u["uid"] for u in users] == ["cuenta-2", "cuenta-1", "admin-1"]
    assert set(users[0]) == {"uid", "alias", "role", "provider", "createdAt"}
    assert "@" not in response.text


def test_deleting_a_user_removes_everything(
    call: Callable[..., Any], accounts: MemoryAccountStore, auth: MemoryAccountAuth
) -> None:
    response = call("DELETE", "/admin/users/cuenta-1")

    assert response.status_code == 204
    assert "cuenta-1" not in accounts.users
    assert "cuenta-1" not in accounts.progress
    assert accounts.reports == {}
    assert "cuenta-1" not in auth.uids


def test_an_admin_cannot_delete_itself_here(
    call: Callable[..., Any], auth: MemoryAccountAuth
) -> None:
    response = call("DELETE", "/admin/users/admin-1")

    assert (response.status_code, error_code(response)) == (400, "cannot_delete_self")
    assert "admin-1" in auth.uids


def test_deleting_an_unknown_user_is_404(call: Callable[..., Any]) -> None:
    response = call("DELETE", "/admin/users/no-existe")

    assert (response.status_code, error_code(response)) == (404, "user_not_found")


# --- Reportes ----------------------------------------------------------------------


def test_lists_every_report_with_all_its_fields(call: Callable[..., Any]) -> None:
    response = call("GET", "/admin/reports")

    assert response.status_code == 200
    body = response.json()["reports"]
    assert [r["id"] for r in body] == ["cuenta-2_r1", "cuenta-2_r2", "cuenta-1_r1"]
    assert body[0]["uid"] == "cuenta-2"  # el admin sí ve quién reportó


def test_filters_reports_by_status_and_sector(call: Callable[..., Any]) -> None:
    by_status = call("GET", "/admin/reports", params={"status": "rejected"}).json()["reports"]
    by_sector = call("GET", "/admin/reports", params={"sectorId": "A1"}).json()["reports"]

    assert [r["id"] for r in by_status] == ["cuenta-2_r2"]
    assert [r["id"] for r in by_sector] == ["cuenta-2_r2", "cuenta-1_r1"]
    assert call("GET", "/admin/reports", params={"status": "otro"}).status_code == 422


def test_deletes_a_report_for_good(
    call: Callable[..., Any], reports: MemoryReportStore
) -> None:
    response = call("DELETE", "/admin/reports/cuenta-2_r1")

    assert response.status_code == 204
    assert "cuenta-2_r1" not in reports.reports
    again = call("DELETE", "/admin/reports/cuenta-2_r1")
    assert (again.status_code, error_code(again)) == (404, "report_not_found")


# --- Juegos ------------------------------------------------------------------------


def test_lists_quiz_questions_by_lesson_order(call: Callable[..., Any]) -> None:
    response = call("GET", "/admin/quizzes")

    assert response.status_code == 200
    quizzes = response.json()["quizzes"]
    assert [q["lessonId"] for q in quizzes] == ["leccion-a", "leccion-b"]
    question = quizzes[0]["questions"][0]
    assert (question["id"], question["correctIndex"], question["tags"]) == (
        "q1",
        1,
        ["A3"],
    )
    assert quizzes[1]["questions"] == []


def test_edits_only_the_fields_sent(
    call: Callable[..., Any], content: MemoryContentStore
) -> None:
    response = call(
        "PATCH",
        "/admin/quizzes/leccion-a/questions/q1",
        json={
            "text": "¿Qué río cruza La Tebaida?",
            "options": ["Malacatos", "Zamora"],
            "correctIndex": 0,
        },
    )

    assert response.status_code == 200, response.text
    saved = content.questions["leccion-a"]["q1"]
    assert saved["text"] == "¿Qué río cruza La Tebaida?"
    assert (saved["options"], saved["correctIndex"]) == (["Malacatos", "Zamora"], 0)
    assert (saved["type"], saved["tags"]) == (
        "multiple_choice",
        ["A3"],
    )  # lo demás, intacto


def test_the_correct_answer_must_point_to_an_option(
    call: Callable[..., Any], content: MemoryContentStore
) -> None:
    # Quitar opciones sin mover la respuesta correcta la dejaría apuntando a la nada.
    response = call(
        "PATCH",
        "/admin/quizzes/leccion-a/questions/q1",
        json={"options": ["Sí", "No"], "correctIndex": 2},
    )

    assert (response.status_code, error_code(response)) == (
        422,
        "invalid_correct_index",
    )
    assert content.questions["leccion-a"]["q1"]["options"] == [
        "Zamora",
        "Malacatos",
        "Jipiro",
    ]


@pytest.mark.parametrize(
    "body",
    [
        {},
        {"id": "q9"},
        {"options": ["Solo una"]},
        {"options": ["Sí", "  "]},
        {"text": ""},
        {"correctIndex": -1},
    ],
    ids=[
        "vacío",
        "campo-de-más",
        "una-opción",
        "opción-vacía",
        "texto-vacío",
        "índice-negativo",
    ],
)
def test_rejects_an_invalid_edit(
    call: Callable[..., Any], body: dict[str, Any]
) -> None:
    assert (
        call("PATCH", "/admin/quizzes/leccion-a/questions/q1", json=body).status_code
        == 422
    )


def test_editing_an_unknown_question_is_404(call: Callable[..., Any]) -> None:
    response = call(
        "PATCH", "/admin/quizzes/leccion-a/questions/q9", json={"text": "Hola"}
    )

    assert (response.status_code, error_code(response)) == (404, "question_not_found")


def test_lists_activities_enabled_by_default(call: Callable[..., Any]) -> None:
    response = call("GET", "/admin/games")

    assert response.status_code == 200
    activities = {a["activityId"]: a for a in response.json()["activities"]}
    assert list(activities) == ["A5-wordsearch", "A5-maze", "B4-quiz"]
    assert activities["A5-wordsearch"]["enabled"] is True  # sin el campo, habilitada
    assert activities["A5-maze"]["enabled"] is False
    assert activities["B4-quiz"]["gameId"] == "B4"


def test_disables_and_enables_an_activity(
    call: Callable[..., Any], content: MemoryContentStore
) -> None:
    off = call(
        "PATCH", "/admin/games/activities/A5-wordsearch", json={"enabled": False}
    )
    on = call("PATCH", "/admin/games/activities/A5-maze", json={"enabled": True})

    assert (off.status_code, off.json()["enabled"]) == (200, False)
    assert (on.status_code, on.json()["enabled"]) == (200, True)
    assert content.games["A5"]["activities"][0]["enabled"] is False


def test_toggling_an_unknown_activity_is_404(call: Callable[..., Any]) -> None:
    response = call("PATCH", "/admin/games/activities/Z9-nada", json={"enabled": False})

    assert (response.status_code, error_code(response)) == (404, "activity_not_found")
