"""POST /events y POST /progress/refresh, con la sesión y el almacén reemplazados."""

from __future__ import annotations

from collections.abc import Iterator
from datetime import UTC, datetime
from typing import Any

import pytest
from fakes import MemoryProgressStore, answers, golden_cases
from fastapi.testclient import TestClient

from app.auth.firebase_auth import CurrentUser, current_user
from app.dependencies import get_now, get_progress_service
from app.main import app as api
from app.services.progress import ProgressService

RULES = golden_cases()["rules"]
NOW = datetime(2026, 11, 18, 15, 0, tzinfo=UTC)  # miércoles 18, 10:00 en Ecuador
ACCOUNT = CurrentUser(uid="u1", role="user", is_anonymous=False, email_verified=True, provider="password")
QUIZ = {
    "id": "u1_leccion-a_quiz_completed_20261118",
    "type": "quiz_completed",
    "refId": "leccion-a",
    "payload": answers("leccion-a"),
}
LESSON = {"id": "u1_leccion-a_lesson_completed", "type": "lesson_completed", "refId": "leccion-a"}
QUESTION = {
    "id": "u1_q-3_question_answered_20261118",
    "type": "question_answered",
    "refId": "q-3",
    "payload": {"selectedIndex": 2},
}
LOGIN = {"id": "u1_app_daily_login_20261118", "type": "daily_login", "refId": "app"}
VIEW = {"id": "u1_A1_content_viewed", "type": "content_viewed", "refId": "A1", "payload": {"contentType": "river_story"}}


@pytest.fixture
def store() -> MemoryProgressStore:
    return MemoryProgressStore(RULES, activities={"A5-sopa", "A5-apagada"}, disabled={"A5-apagada"})


@pytest.fixture
def client(store: MemoryProgressStore) -> Iterator[TestClient]:
    api.dependency_overrides[get_progress_service] = lambda: ProgressService(store)
    api.dependency_overrides[current_user] = lambda: ACCOUNT
    api.dependency_overrides[get_now] = lambda: NOW
    try:
        yield TestClient(api)
    finally:
        api.dependency_overrides.clear()


def error_code(response: Any) -> str:
    body = response.json()["error"]
    assert body["message"] and body["requestId"]
    return body["code"]


def test_without_a_token_the_api_answers_401(store: MemoryProgressStore) -> None:
    api.dependency_overrides[get_progress_service] = lambda: ProgressService(store)
    try:
        events = TestClient(api).post("/events", json=QUIZ)
        refresh = TestClient(api).post("/progress/refresh")
    finally:
        api.dependency_overrides.clear()

    assert (events.status_code, error_code(events)) == (401, "missing_token")
    assert (refresh.status_code, error_code(refresh)) == (401, "missing_token")
    assert store.events == {}


def test_a_guest_gets_403_and_nothing_is_saved(store: MemoryProgressStore) -> None:
    # ADR-0026: un invitado no acumula progreso.
    guest = CurrentUser(uid="u1", role="user", is_anonymous=True, provider="anonymous")
    api.dependency_overrides[get_progress_service] = lambda: ProgressService(store)
    api.dependency_overrides[current_user] = lambda: guest
    try:
        events = TestClient(api).post("/events", json=QUIZ)
        refresh = TestClient(api).post("/progress/refresh")
    finally:
        api.dependency_overrides.clear()

    assert (events.status_code, error_code(events)) == (403, "account_required")
    assert (refresh.status_code, error_code(refresh)) == (403, "account_required")
    assert store.events == {}
    assert store.progress == {}


def test_a_new_event_is_processed(client: TestClient, store: MemoryProgressStore) -> None:
    response = client.post(
        "/events",
        json={**QUIZ, "clientCreatedAt": "2026-11-18T09:59:00-05:00"},
    )

    assert response.status_code == 200
    assert response.json() == {
        "status": "processed",
        "pointsAwarded": 35,
        "totalPoints": 35,
        "level": 1,
        "newBadges": ["primera-trivia", "guardian-a"],
        "completedMissions": ["trivia-del-dia_20261118"],
    }
    saved = store.events[QUIZ["id"]]
    assert saved["uid"] == "u1"
    assert saved["payload"] == answers("leccion-a")
    assert saved["clientCreatedAt"] == "2026-11-18T09:59:00-05:00"
    assert store.progress["u1"]["totalPoints"] == 35


def test_sending_the_same_event_again_is_a_duplicate(client: TestClient) -> None:
    client.post("/events", json=QUIZ)

    response = client.post("/events", json=QUIZ)

    assert response.status_code == 200
    assert response.json() == {
        "status": "duplicate",
        "pointsAwarded": 0,
        "totalPoints": 35,
        "level": 1,
        "newBadges": [],
        "completedMissions": [],
    }


@pytest.mark.parametrize(("event", "points"), [(LOGIN, 5), (VIEW, 10)], ids=["daily_login", "content_viewed"])
def test_informative_activity_counts_once(client: TestClient, store: MemoryProgressStore, event: dict[str, Any], points: int) -> None:
    # ADR-0027: el segundo ingreso del día y la segunda lectura no suman.
    first = client.post("/events", json=event)
    again = client.post("/events", json=event)

    assert (first.status_code, first.json()["status"], first.json()["pointsAwarded"]) == (200, "processed", points)
    assert (again.status_code, again.json()["status"], again.json()["pointsAwarded"]) == (200, "duplicate", 0)
    assert store.progress["u1"]["totalPoints"] == points
    assert store.events[event["id"]]["payload"] == event.get("payload", {})


def test_a_game_activity_that_exists_is_processed(client: TestClient) -> None:
    response = client.post(
        "/events", json={"id": "u1_A5-sopa_game_completed_20261118", "type": "game_completed", "refId": "A5-sopa"}
    )

    assert (response.status_code, response.json()["pointsAwarded"]) == (200, 10)


@pytest.mark.parametrize("day", ["20261111", "20261119"], ids=["7 días atrás", "1 día adelante"])
def test_dates_inside_the_window_are_accepted(client: TestClient, day: str) -> None:
    response = client.post("/events", json={**QUIZ, "id": f"u1_leccion-a_quiz_completed_{day}"})

    assert response.status_code == 200


@pytest.mark.parametrize(
    ("event", "code"),
    [
        ({**QUIZ, "id": "u2_leccion-a_quiz_completed_20261118"}, "invalid_event"),
        ({"id": "u1_conoce-el-a_mission_completed", "type": "mission_completed", "refId": "conoce-el-a"}, "invalid_event"),
        ({**QUIZ, "id": "u1_leccion-a_quiz_completed"}, "invalid_event"),
        ({**QUIZ, "id": "u1_leccion-a_quiz_completed_20261110"}, "invalid_event"),
        ({**QUIZ, "id": "u1_leccion-a_quiz_completed_20261120"}, "invalid_event"),
        ({"id": "u1_A5-nada_game_completed_20261118", "type": "game_completed", "refId": "A5-nada"}, "unknown_activity"),
        (
            {"id": "u1_A5-apagada_game_completed_20261118", "type": "game_completed", "refId": "A5-apagada"},
            "activity_disabled",
        ),
        ({"id": "u1_home_daily_login_20261118", "type": "daily_login", "refId": "home"}, "invalid_event"),
        ({**VIEW, "id": "u1_A1_content_viewed_20261118"}, "invalid_event"),
        ({**VIEW, "id": "u1_B1_content_viewed", "refId": "B1"}, "unknown_content"),
        ({**VIEW, "payload": {"contentType": "eco_report"}}, "unknown_content"),
        ({**VIEW, "payload": {}}, "unknown_content"),
        ({**LESSON, "id": "u1_leccion-x_lesson_completed", "refId": "leccion-x"}, "unknown_lesson"),
        ({**QUIZ, "id": "u1_leccion-x_quiz_completed_20261118", "refId": "leccion-x"}, "unknown_lesson"),
        ({**QUIZ, "payload": {}}, "invalid_payload"),
        ({**QUIZ, "payload": {"answers": []}}, "invalid_payload"),
        ({**QUIZ, "payload": {"answers": [{"questionId": "q-3", "selectedIndex": 0}]}}, "invalid_payload"),
        (
            {**QUIZ, "payload": {"answers": [{"questionId": "q-1", "selectedIndex": 0}] * 2}},
            "invalid_payload",
        ),
        ({**QUIZ, "payload": {"answers": [{"questionId": "q-1", "selectedIndex": 3}]}}, "invalid_payload"),
        ({**QUIZ, "payload": {"answers": ["q-1"]}}, "invalid_payload"),
        ({**QUESTION, "id": "u1_q-9_question_answered_20261118", "refId": "q-9"}, "unknown_question"),
        ({**QUESTION, "payload": {}}, "invalid_payload"),
        ({**QUESTION, "payload": {"selectedIndex": -1}}, "invalid_payload"),
        ({**QUESTION, "payload": {"selectedIndex": True}}, "invalid_payload"),
        ({**QUIZ, "points": 999}, "invalid_request"),
        ({"type": "quiz_completed", "refId": "leccion-a"}, "invalid_request"),
    ],
    ids=[
        "ID de otro usuario",
        "tipo que solo emite el backend",
        "sin fecha",
        "8 días atrás",
        "2 días adelante",
        "actividad que no existe",
        "actividad deshabilitada por el admin",
        "ingreso diario con otro refId",
        "contenido con fecha",
        "contenido sin premio",
        "contentType que no coincide",
        "contenido sin contentType",
        "lección que no existe",
        "trivia de una lección que no existe",
        "trivia sin respuestas",
        "trivia con la lista de respuestas vacía",
        "trivia con una pregunta de otra lección",
        "trivia con una pregunta respondida dos veces",
        "trivia con una opción que no existe",
        "trivia con una respuesta mal formada",
        "pregunta que no existe",
        "pregunta sin selectedIndex",
        "pregunta con una opción negativa",
        "pregunta con un booleano por opción",
        "el cliente envía puntos",
        "sin ID",
    ],
)
def test_invalid_events_answer_422(
    client: TestClient, store: MemoryProgressStore, event: dict[str, Any], code: str
) -> None:
    response = client.post("/events", json=event)

    assert (response.status_code, error_code(response)) == (422, code)
    assert store.events == {}
    assert store.progress == {}


@pytest.mark.parametrize("event", [LESSON, QUESTION], ids=["lección", "pregunta"])
def test_a_lesson_or_question_that_exists_is_processed(
    client: TestClient, store: MemoryProgressStore, event: dict[str, Any]
) -> None:
    response = client.post("/events", json=event)

    assert response.status_code == 200
    assert response.json()["status"] == "processed"
    assert event["id"] in store.events


def test_only_the_validated_fields_of_the_payload_are_saved(client: TestClient, store: MemoryProgressStore) -> None:
    # Regla 5: un `score` u otra clave del cliente no llega a progress_events.
    quiz_answers = [{**answer, "correct": True} for answer in answers("leccion-a")["answers"]]
    quiz = {**QUIZ, "payload": {"answers": quiz_answers, "score": 5}}
    question = {**QUESTION, "payload": {"selectedIndex": 2, "score": 1}}

    responses = [client.post("/events", json=event) for event in (quiz, question)]

    assert [response.status_code for response in responses] == [200, 200]
    assert store.events[QUIZ["id"]]["payload"] == answers("leccion-a")
    assert store.events[QUESTION["id"]]["payload"] == {"selectedIndex": 2}


def test_a_lesson_without_questions_can_be_completed_but_has_no_quiz(
    client: TestClient, store: MemoryProgressStore
) -> None:
    store.lessons = {**store.lessons, "leccion-sin-trivia": {}}
    lesson = {**LESSON, "id": "u1_leccion-sin-trivia_lesson_completed", "refId": "leccion-sin-trivia"}
    quiz = {**QUIZ, "id": "u1_leccion-sin-trivia_quiz_completed_20261118", "refId": "leccion-sin-trivia"}

    completed = client.post("/events", json=lesson)
    quizzed = client.post("/events", json=quiz)

    assert completed.status_code == 200
    assert (quizzed.status_code, error_code(quizzed)) == (422, "invalid_payload")


def test_without_rules_the_api_answers_503(client: TestClient, store: MemoryProgressStore) -> None:
    store.rules = None

    events = client.post("/events", json=QUIZ)
    refresh = client.post("/progress/refresh")

    assert (events.status_code, error_code(events)) == (503, "rules_unavailable")
    assert (refresh.status_code, error_code(refresh)) == (503, "rules_unavailable")
    assert store.events == {}


def test_refresh_writes_the_summary_of_a_new_user(client: TestClient, store: MemoryProgressStore) -> None:
    response = client.post("/progress/refresh")

    assert response.status_code == 200
    body = response.json()
    assert (body["totalPoints"], body["level"]["number"], body["streakDays"]) == (0, 1, 0)
    assert store.progress["u1"]["totalPoints"] == 0


def test_refresh_moves_the_missions_to_the_current_day(client: TestClient, store: MemoryProgressStore) -> None:
    client.post("/events", json=QUIZ)
    api.dependency_overrides[get_now] = lambda: datetime(2026, 11, 19, 15, 0, tzinfo=UTC)

    body = client.post("/progress/refresh").json()

    daily = next(mission for mission in body["missions"] if mission["ruleId"] == "trivia-del-dia")
    assert (daily["id"], daily["current"], daily["completed"]) == ("trivia-del-dia_20261119", 0, False)
    assert (body["totalPoints"], body["streakDays"]) == (35, 1)
    assert store.progress["u1"]["missions"] == body["missions"]
