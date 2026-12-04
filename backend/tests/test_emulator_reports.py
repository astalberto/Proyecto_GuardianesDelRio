"""Contra los emuladores: crear y moderar reportes con Firestore y tokens reales (ADR-0025, ADR-0030).

Se salta sin el emulador. Desde `firebase/` (en Windows, con barras invertidas):

    firebase emulators:exec --only auth,firestore --project demo-guardianes "cd ../backend && .venv/Scripts/python -m pytest -m emulator"
"""

from __future__ import annotations

import os
import uuid
from collections.abc import Iterator
from datetime import UTC, datetime

import firebase_admin
import httpx
import pytest
from fastapi.testclient import TestClient
from google.api_core.exceptions import NotFound
from google.auth.credentials import AnonymousCredentials
from google.cloud import firestore

from app import firebase as app_firebase
from app.auth.firebase_auth import CurrentUser
from app.config import get_settings
from app.dependencies import get_now, get_report_service
from app.main import app as api
from app.repositories.firestore_reports import FirestoreReportStore
from app.schemas.reports import ReportIn
from app.services.reports import ReportService

pytestmark = [
    pytest.mark.emulator,
    pytest.mark.skipif(
        not os.environ.get("FIRESTORE_EMULATOR_HOST"),
        reason="Necesita el emulador de Firestore",
    ),
]

needs_auth = pytest.mark.skipif(
    not os.environ.get("FIREBASE_AUTH_EMULATOR_HOST"),
    reason="Necesita también el emulador de Auth",
)

PROJECT = os.environ.get("GCLOUD_PROJECT", "demo-guardianes")
NOW = datetime(2026, 11, 22, 15, 0, tzinfo=UTC)
DRAFT = {
    "id": "telefono-0001",
    "category": "trash",
    "sectorId": "A1",
    "description": "Bolsas en la orilla",
}


@pytest.fixture(scope="module")
def db() -> firestore.Client:
    client = firestore.Client(project=PROJECT, credentials=AnonymousCredentials())
    client.document("sectors/A1").set({"id": "A1", "name": "Sector Capulí II"})
    return client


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
    host = os.environ["FIREBASE_AUTH_EMULATOR_HOST"]
    return f"http://{host}/identitytoolkit.googleapis.com/v1/{path}"


def _token(*, email: str | None = None, verified: bool = False) -> tuple[str, str]:
    """Crea una cuenta en el emulador (invitado si no hay correo); devuelve uid y token."""
    password = "secreta123"
    body: dict[str, object] = {"returnSecureToken": True}
    if email:
        body |= {"email": email, "password": password}
    signup = httpx.post(_auth_url("accounts:signUp?key=demo-key"), json=body)
    signup.raise_for_status()
    uid, token = signup.json()["localId"], signup.json()["idToken"]
    if verified:
        # Marcar el correo como verificado y entrar de nuevo: el claim llega en el token nuevo.
        httpx.post(
            _auth_url(f"projects/{PROJECT}/accounts:update"),
            json={"localId": uid, "emailVerified": True},
            headers={"Authorization": "Bearer owner"},
        ).raise_for_status()
        login = httpx.post(
            _auth_url("accounts:signInWithPassword?key=demo-key"),
            json={"email": email, "password": password, "returnSecureToken": True},
        )
        login.raise_for_status()
        token = login.json()["idToken"]
    return uid, token


def _call(
    db: firestore.Client, method: str, path: str, token: str, **kwargs: object
) -> httpx.Response:
    api.dependency_overrides[get_report_service] = lambda: ReportService(
        FirestoreReportStore(db)
    )
    api.dependency_overrides[get_now] = lambda: NOW
    try:
        return TestClient(api).request(
            method, path, headers={"Authorization": f"Bearer {token}"}, **kwargs
        )
    finally:
        api.dependency_overrides.clear()


def _saved(db: firestore.Client, uid: str) -> list[firestore.DocumentSnapshot]:
    query = db.collection("reports").where(
        filter=firestore.FieldFilter("uid", "==", uid)
    )
    return list(query.stream())


def test_a_resend_does_not_duplicate_the_report(db: firestore.Client) -> None:
    user = CurrentUser(
        uid=f"e2e-{uuid.uuid4().hex[:12]}",
        role="user",
        is_anonymous=False,
        email_verified=True,
    )
    service = ReportService(FirestoreReportStore(db))
    draft = ReportIn(
        id="cliente-0001", category="trash", sectorId="A1", description="Bolsas"
    )

    first = service.create(
        user=user, draft=draft, now=NOW, photo_uploads_enabled=False, cloud_name=""
    )
    again = service.create(
        user=user,
        draft=draft,
        now=datetime(2026, 11, 23, tzinfo=UTC),
        photo_uploads_enabled=False,
        cloud_name="",
    )

    assert first.created and not again.created
    assert again.report == first.report  # la misma fecha: devuelve el guardado
    docs = _saved(db, user.uid)
    assert [doc.id for doc in docs] == [f"{user.uid}_cliente-0001"]
    assert docs[0].to_dict()["status"] == "received"


@needs_auth
def test_a_verified_account_saves_the_report_through_the_api(
    db: firestore.Client, emulator_admin: None
) -> None:
    uid, token = _token(email=f"{uuid.uuid4().hex[:8]}@ejemplo.com", verified=True)

    first = _call(db, "POST", "/reports/new", token, json=DRAFT)
    again = _call(db, "POST", "/reports/new", token, json=DRAFT)

    assert first.status_code == 201, first.text
    assert again.status_code == 200  # reenvío del teléfono: el mismo reporte
    assert again.json() == first.json()
    docs = _saved(db, uid)
    assert [doc.id for doc in docs] == [f"{uid}_telefono-0001"]
    saved = docs[0].to_dict()
    assert (saved["uid"], saved["anonymous"]) == (uid, False)
    assert (saved["category"], saved["sectorId"], saved["status"]) == (
        "trash",
        "A1",
        "received",
    )
    assert saved["description"] == "Bolsas en la orilla"
    assert saved["createdAt"] == NOW


@needs_auth
def test_a_guest_or_an_unverified_account_saves_nothing(
    db: firestore.Client, emulator_admin: None
) -> None:
    guest_uid, guest_token = _token()
    unverified_uid, unverified_token = _token(
        email=f"{uuid.uuid4().hex[:8]}@ejemplo.com"
    )

    guest = _call(db, "POST", "/reports/new", guest_token, json=DRAFT)
    unverified = _call(db, "POST", "/reports/new", unverified_token, json=DRAFT)

    assert (guest.status_code, guest.json()["error"]["code"]) == (
        403,
        "account_required",
    )
    assert (unverified.status_code, unverified.json()["error"]["code"]) == (
        403,
        "email_not_verified",
    )
    assert _saved(db, guest_uid) == []
    assert _saved(db, unverified_uid) == []



def test_the_store_moderates_a_real_report(db: firestore.Client) -> None:
    # `get` y `update` de verdad: cambia solo esos campos y no crea un reporte que no existe.
    store = FirestoreReportStore(db)
    owner = f"e2e-{uuid.uuid4().hex[:12]}"
    report_id = f"{owner}_r1"
    data = {"uid": owner, "anonymous": False, "category": "trash", "sectorId": "A1",
            "status": "received", "createdAt": NOW, "description": "Bolsas"}
    db.document(f"reports/{report_id}").set(data)

    store.update(report_id, {"status": "in_review", "moderatedBy": "admin-1", "moderatedAt": NOW})

    saved = store.get(report_id)
    assert saved is not None
    assert (saved["status"], saved["moderatedBy"], saved["moderatedAt"]) == ("in_review", "admin-1", NOW)
    assert saved["description"] == "Bolsas"
    assert store.get(f"{owner}_no-existe") is None
    with pytest.raises(NotFound):
        store.update(f"{owner}_no-existe", {"status": "approved"})
    assert store.get(f"{owner}_no-existe") is None


def test_publishing_and_deleting_a_report_keeps_the_public_copy_in_step(db: firestore.Client) -> None:
    # ADR-0035: borrar el reporte también borra su copia de publicReports.
    store = FirestoreReportStore(db)
    owner = f"e2e-{uuid.uuid4().hex[:12]}"
    report_id = f"{owner}_r2"
    public_id = uuid.uuid4().hex
    db.document(f"reports/{report_id}").set(
        {"uid": owner, "anonymous": False, "category": "trash", "sectorId": "A1",
         "status": "approved", "createdAt": NOW, "publicId": public_id}
    )

    store.publish(public_id, {"category": "trash", "sectorId": "A1", "status": "approved", "updatedAt": NOW})
    assert db.document(f"publicReports/{public_id}").get().to_dict()["status"] == "approved"

    assert store.delete(report_id) is True
    assert not db.document(f"publicReports/{public_id}").get().exists
    store.unpublish(public_id)  # ya no existía: no es un error
