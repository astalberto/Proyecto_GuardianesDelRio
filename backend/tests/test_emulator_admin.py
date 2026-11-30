"""Perfil de administrador contra los emuladores: almacenes reales y un token de admin real.

Se salta sin los emuladores. Desde `firebase/` (en Windows, con barras invertidas):

    firebase emulators:exec --only auth,firestore --project demo-guardianes "cd ../backend && .venv/Scripts/python -m pytest -m emulator"
"""

from __future__ import annotations

import json
import os
import uuid
from collections.abc import Iterator

import firebase_admin
import httpx
import pytest
from fastapi.testclient import TestClient
from google.auth.credentials import AnonymousCredentials
from google.cloud import firestore

from app import firebase as app_firebase
from app.config import get_settings
from app.dependencies import (
    get_account_service,
    get_content_admin_service,
    get_report_service,
)
from app.main import app as api
from app.repositories.firestore_content_admin import FirestoreContentStore
from app.repositories.firestore_reports import FirestoreReportStore
from app.repositories.firestore_users import FirebaseAccountAuth, FirestoreAccountStore
from app.services.accounts import AccountService
from app.services.content_admin import ContentAdminService
from app.services.reports import ReportService

pytestmark = [
    pytest.mark.emulator,
    pytest.mark.skipif(
        not (
            os.environ.get("FIRESTORE_EMULATOR_HOST")
            and os.environ.get("FIREBASE_AUTH_EMULATOR_HOST")
        ),
        reason="Necesita los emuladores de Auth y Firestore (firebase emulators:exec)",
    ),
]

PROJECT = os.environ.get("GCLOUD_PROJECT", "demo-guardianes")


@pytest.fixture(scope="module")
def db() -> firestore.Client:
    return firestore.Client(project=PROJECT, credentials=AnonymousCredentials())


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


def _auth_url(path: str) -> str:
    return f"http://{os.environ['FIREBASE_AUTH_EMULATOR_HOST']}/identitytoolkit.googleapis.com/v1/{path}"


def _account(*, role: str | None = None) -> tuple[str, str]:
    """Crea una cuenta verificada (con el claim `role`, si se pide) y devuelve uid y token."""
    email, password = f"{uuid.uuid4().hex[:8]}@ejemplo.com", "secreta123"
    owner = {"Authorization": "Bearer owner"}
    created = httpx.post(
        _auth_url(f"projects/{PROJECT}/accounts"),
        json={"email": email, "password": password, "emailVerified": True},
        headers=owner,
    )
    created.raise_for_status()
    uid = created.json()["localId"]
    if role:
        # Como set_custom_user_claims del Admin SDK: el claim se pone con accounts:update.
        httpx.post(
            _auth_url(f"projects/{PROJECT}/accounts:update"),
            json={"localId": uid, "customAttributes": json.dumps({"role": role})},
            headers=owner,
        ).raise_for_status()
    login = httpx.post(
        _auth_url("accounts:signInWithPassword?key=demo-key"),
        json={"email": email, "password": password, "returnSecureToken": True},
    )
    login.raise_for_status()
    return uid, login.json()["idToken"]


def test_toggling_an_activity_rewrites_only_that_one(db: firestore.Client) -> None:
    game_id = f"G{uuid.uuid4().hex[:6]}"
    db.document(f"games/{game_id}").set(
        {
            "title": "Prueba",
            "activities": [
                {"id": f"{game_id}-sopa", "type": "word_search", "title": "Sopa"},
                {"id": f"{game_id}-quiz", "type": "quiz", "title": "Quiz"},
            ],
        }
    )
    store = FirestoreContentStore(db)

    assert store.set_activity_enabled(game_id, f"{game_id}-quiz", False)
    assert not store.set_activity_enabled(game_id, f"{game_id}-nada", False)

    saved = db.document(f"games/{game_id}").get().to_dict()
    assert saved["activities"][1] == {
        "id": f"{game_id}-quiz",
        "type": "quiz",
        "title": "Quiz",
        "enabled": False,
    }
    assert "enabled" not in saved["activities"][0]
    assert saved["title"] == "Prueba"


def test_editing_a_question_keeps_the_other_fields(db: firestore.Client) -> None:
    lesson = f"leccion-{uuid.uuid4().hex[:6]}"
    ref = db.document(f"lessons/{lesson}/questions/q1")
    ref.set({"text": "Antes", "options": ["A", "B"], "correctIndex": 0, "tags": ["x"]})
    store = FirestoreContentStore(db)

    saved = store.update_question(lesson, "q1", lambda q: {**q, "text": "Después"})

    assert saved is not None
    assert ref.get().to_dict() == {
        "text": "Después",
        "options": ["A", "B"],
        "correctIndex": 0,
        "tags": ["x"],
    }
    assert store.update_question(lesson, "q9", lambda q: q) is None


def test_deleting_a_report_is_for_good(db: firestore.Client) -> None:
    doc_id = f"e2e-{uuid.uuid4().hex[:8]}_r1"
    db.document(f"reports/{doc_id}").set({"uid": "x", "status": "received"})
    store = FirestoreReportStore(db)

    assert store.delete(doc_id)
    assert not db.document(f"reports/{doc_id}").get().exists
    assert not store.delete(doc_id)


def test_an_admin_token_runs_the_admin_routes(
    db: firestore.Client, emulator_admin: None
) -> None:
    admin_uid, admin_token = _account(role="admin")
    victim_uid, _ = _account()
    _, user_token = _account()
    db.document(f"users/{victim_uid}").set(
        {"alias": "Víctima", "role": "user", "provider": "password"}
    )
    db.document(f"reports/{victim_uid}_r1").set(
        {"uid": victim_uid, "status": "received"}
    )

    api.dependency_overrides[get_account_service] = lambda: AccountService(
        FirestoreAccountStore(db), FirebaseAccountAuth()
    )
    api.dependency_overrides[get_report_service] = lambda: ReportService(
        FirestoreReportStore(db)
    )
    api.dependency_overrides[get_content_admin_service] = lambda: ContentAdminService(
        FirestoreContentStore(db)
    )
    try:
        client = TestClient(api)
        as_admin = {"Authorization": f"Bearer {admin_token}"}
        users = client.get("/admin/users", headers=as_admin)
        forbidden = client.get(
            "/admin/users", headers={"Authorization": f"Bearer {user_token}"}
        )
        deleted = client.delete(f"/admin/users/{victim_uid}", headers=as_admin)
        again = client.delete(f"/admin/users/{victim_uid}", headers=as_admin)
    finally:
        api.dependency_overrides.clear()

    assert users.status_code == 200, users.text
    assert victim_uid in [u["uid"] for u in users.json()["users"]]
    assert forbidden.status_code == 403  # una cuenta normal no entra
    assert deleted.status_code == 204
    assert again.status_code == 404  # la cuenta de Auth ya no existe
    assert not db.document(f"users/{victim_uid}").get().exists
    assert not db.document(f"reports/{victim_uid}_r1").get().exists
    assert admin_uid != victim_uid
