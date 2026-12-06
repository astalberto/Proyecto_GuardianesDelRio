"""Contra el Emulator Suite: transacción, idempotencia y sesión reales (TESTING_DEPLOYMENT §1.4).

Sin los emuladores estas pruebas se saltan. Desde `firebase/`:

    firebase emulators:exec --only auth,firestore --project demo-guardianes "cd ../backend && .venv/Scripts/python -m pytest -m emulator"

(en Windows, con barras invertidas en las rutas).
"""

from __future__ import annotations

import os
import uuid
from collections.abc import Iterator
from concurrent.futures import ThreadPoolExecutor
from datetime import UTC, datetime

import firebase_admin
import httpx
import pytest
from fakes import answers, golden_cases
from fastapi.testclient import TestClient
from google.auth.credentials import AnonymousCredentials
from google.cloud import firestore

from app import firebase as app_firebase
from app.config import get_settings
from app.dependencies import get_now, get_progress_service
from app.main import app as api
from app.repositories.firestore_repo import FirestoreProgressStore
from app.services.progress import EventResult, ProgressService

pytestmark = [
    pytest.mark.emulator,
    pytest.mark.skipif(
        not (os.environ.get("FIRESTORE_EMULATOR_HOST") and os.environ.get("FIREBASE_AUTH_EMULATOR_HOST")),
        reason="Necesita los emuladores de Auth y Firestore (firebase emulators:exec)",
    ),
]

PROJECT = os.environ.get("GCLOUD_PROJECT", "demo-guardianes")
NOW = datetime(2026, 11, 18, 15, 0, tzinfo=UTC)  # miércoles 18, 10:00 en Ecuador


@pytest.fixture(scope="module")
def db() -> firestore.Client:
    client = firestore.Client(project=PROJECT, credentials=AnonymousCredentials())
    client.document("config/gamification").set(golden_cases()["rules"])
    client.document("games/A5").set(
        {"id": "A5", "activities": [{"id": "A5-sopa"}, {"id": "A5-apagada", "enabled": False}]}
    )
    for lesson_id, questions in golden_cases()["lessons"].items():
        client.document(f"lessons/{lesson_id}").set({"id": lesson_id})
        for question_id, options in questions.items():
            client.document(f"lessons/{lesson_id}/questions/{question_id}").set(
                {"id": question_id, "options": [f"opción {n}" for n in range(options)], "correctIndex": 0}
            )
    return client


@pytest.fixture
def uid() -> str:
    return f"e2e-{uuid.uuid4().hex[:12]}"


@pytest.fixture
def emulator_admin(monkeypatch: pytest.MonkeyPatch) -> Iterator[None]:
    """El Admin SDK con el proyecto del emulador: el `aud` del token tiene que coincidir."""
    monkeypatch.setenv("FIREBASE_PROJECT_ID", PROJECT)
    _reset_admin()
    yield
    _reset_admin()


def _reset_admin() -> None:
    get_settings.cache_clear()
    app_firebase.get_app.cache_clear()
    try:
        firebase_admin.delete_app(firebase_admin.get_app())
    except ValueError:
        pass  # no había una app inicializada


def _service(db: firestore.Client) -> ProgressService:
    return ProgressService(FirestoreProgressStore(db))


def _submit(service: ProgressService, uid: str, event_type: str, ref_id: str, *, dated: bool = True) -> EventResult:
    event_id = f"{uid}_{ref_id}_{event_type}" + ("_20261118" if dated else "")
    return service.submit(
        uid=uid,
        event_id=event_id,
        event_type=event_type,
        ref_id=ref_id,
        payload=_payload(event_type, ref_id),
        client_created_at=None,
        now=NOW,
    )


def _payload(event_type: str, ref_id: str) -> dict[str, object]:
    if event_type == "quiz_completed":
        return answers(ref_id)
    return {"selectedIndex": 0} if event_type == "question_answered" else {}


def _event_ids(db: firestore.Client, uid: str) -> list[str]:
    query = db.collection("progress_events").where(filter=firestore.FieldFilter("uid", "==", uid))
    return sorted(snapshot.id for snapshot in query.stream())


def test_the_same_event_twice_awards_points_once(db: firestore.Client, uid: str) -> None:
    service = _service(db)

    first = _submit(service, uid, "quiz_completed", "leccion-a")
    again = _submit(service, uid, "quiz_completed", "leccion-a")

    assert (first.status, first.total_points) == ("processed", 35)
    assert (again.status, again.points_awarded, again.total_points) == ("duplicate", 0, 35)
    progress = db.document(f"progress/{uid}").get().to_dict()
    assert progress["totalPoints"] == 35
    assert progress["state"]["counts"] == {"quiz_completed": 1, "mission_completed": 1}
    assert _event_ids(db, uid) == sorted(
        [f"{uid}_leccion-a_quiz_completed_20261118", f"{uid}_trivia-del-dia_20261118_mission_completed"]
    )


def test_the_store_reads_enabled_from_the_game_document(db: firestore.Client) -> None:
    store = FirestoreProgressStore(db)

    assert store.activity_enabled("A5-sopa") is True
    assert store.activity_enabled("A5-apagada") is False
    assert store.activity_enabled("A5-nada") is None
    assert store.activity_enabled("Z9-nada") is None


def test_the_store_reads_the_lessons_and_their_questions(db: firestore.Client) -> None:
    store = FirestoreProgressStore(db)

    catalog = store.lesson_catalog()

    assert catalog["leccion-a"] == {"q-1": 3, "q-2": 3}
    assert catalog["leccion-b"] == {"q-3": 3, "q-4": 3}


def test_the_lesson_catalog_is_read_again_only_after_its_ttl(db: firestore.Client) -> None:
    clock = [1000.0]
    store = FirestoreProgressStore(db, lessons_ttl_seconds=3600, monotonic=lambda: clock[0])
    assert "leccion-tardia" not in store.lesson_catalog()
    db.document("lessons/leccion-tardia").set({"id": "leccion-tardia"})

    clock[0] += 3599
    cached = store.lesson_catalog()
    clock[0] += 2
    fresh = store.lesson_catalog()

    assert "leccion-tardia" not in cached
    assert fresh["leccion-tardia"] == {}


def test_concurrent_events_of_one_user_add_up(db: firestore.Client, uid: str) -> None:
    # La transacción lee progress/{uid}: dos eventos a la vez no se pisan.
    service = _service(db)
    refs = ["q-1", "q-2", "q-3", "q-4"]

    with ThreadPoolExecutor(max_workers=len(refs)) as pool:
        results = list(pool.map(lambda ref: _submit(service, uid, "question_answered", ref), refs))

    assert [result.status for result in results] == ["processed"] * 4
    assert sum(result.points_awarded for result in results) == 4 * 2 + 25
    progress = db.document(f"progress/{uid}").get().to_dict()
    assert progress["totalPoints"] == 33
    assert progress["state"]["counts"]["question_answered"] == 4
    missions = [event_id for event_id in _event_ids(db, uid) if event_id.endswith("_mission_completed")]
    assert missions == [f"{uid}_tres-preguntas_20261116_mission_completed"]


def _emulator_token(body: dict[str, object]) -> tuple[str, str]:
    """Crea una cuenta en el emulador de Auth y devuelve su uid y su ID token."""
    host = os.environ["FIREBASE_AUTH_EMULATOR_HOST"]
    signup = httpx.post(
        f"http://{host}/identitytoolkit.googleapis.com/v1/accounts:signUp?key=demo-key",
        json={"returnSecureToken": True, **body},
    )
    signup.raise_for_status()
    return signup.json()["localId"], signup.json()["idToken"]


def test_a_guest_token_from_the_emulator_is_rejected(db: firestore.Client, emulator_admin: None) -> None:
    # ADR-0026: un invitado no acumula progreso.
    uid, token = _emulator_token({})
    event = {"id": f"{uid}_leccion-a_quiz_completed_20261118", "type": "quiz_completed", "refId": "leccion-a"}
    api.dependency_overrides[get_progress_service] = lambda: _service(db)
    api.dependency_overrides[get_now] = lambda: NOW
    try:
        response = TestClient(api).post("/events", json=event, headers={"Authorization": f"Bearer {token}"})
    finally:
        api.dependency_overrides.clear()

    assert (response.status_code, response.json()["error"]["code"]) == (403, "account_required")
    assert not db.document(f"progress/{uid}").get().exists


def test_an_account_token_from_the_emulator_scores_through_the_api(db: firestore.Client, emulator_admin: None) -> None:
    uid, token = _emulator_token({"email": f"{uuid.uuid4().hex[:8]}@ejemplo.com", "password": "secreta123"})
    event = {
        "id": f"{uid}_leccion-a_quiz_completed_20261118",
        "type": "quiz_completed",
        "refId": "leccion-a",
        "payload": answers("leccion-a"),
    }
    api.dependency_overrides[get_progress_service] = lambda: _service(db)
    api.dependency_overrides[get_now] = lambda: NOW
    try:
        client = TestClient(api)
        headers = {"Authorization": f"Bearer {token}"}
        first = client.post("/events", json=event, headers=headers)
        again = client.post("/events", json=event, headers=headers)
        someone_else = client.post(
            "/events", json={**event, "id": "otro_leccion-a_quiz_completed_20261118"}, headers=headers
        )
        forged = client.post("/events", json=event, headers={"Authorization": "Bearer no-es-un-token"})
        refresh = client.post("/progress/refresh", headers=headers)
    finally:
        api.dependency_overrides.clear()

    assert (first.status_code, first.json()["status"], first.json()["totalPoints"]) == (200, "processed", 35)
    assert (again.status_code, again.json()["status"]) == (200, "duplicate")
    assert someone_else.status_code == 422
    assert forged.status_code == 401
    assert (refresh.status_code, refresh.json()["totalPoints"]) == (200, 35)
    assert db.document(f"progress/{uid}").get().to_dict()["totalPoints"] == 35
