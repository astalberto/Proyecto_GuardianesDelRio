"""Contra el emulador de Firestore: `reports/{uid}_{id}` se crea una sola vez (ADR-0025).

Se salta sin el emulador. Desde `firebase/` (en Windows, con barras invertidas):

    firebase emulators:exec --only auth,firestore --project demo-guardianes "cd ../backend && .venv/Scripts/python -m pytest -m emulator"
"""

from __future__ import annotations

import os
import uuid
from datetime import UTC, datetime

import pytest
from google.auth.credentials import AnonymousCredentials
from google.cloud import firestore

from app.auth.firebase_auth import CurrentUser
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

PROJECT = os.environ.get("GCLOUD_PROJECT", "demo-guardianes")
NOW = datetime(2026, 11, 22, 15, 0, tzinfo=UTC)


@pytest.fixture(scope="module")
def db() -> firestore.Client:
    client = firestore.Client(project=PROJECT, credentials=AnonymousCredentials())
    client.document("sectors/A1").set({"id": "A1", "name": "Sector Capulí II"})
    return client


def test_a_resend_does_not_duplicate_the_report(db: firestore.Client) -> None:
    user = CurrentUser(
        uid=f"e2e-{uuid.uuid4().hex[:12]}", role="user", is_anonymous=False, email_verified=True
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
    docs = list(
        db.collection("reports")
        .where(filter=firestore.FieldFilter("uid", "==", user.uid))
        .stream()
    )
    assert [doc.id for doc in docs] == [f"{user.uid}_cliente-0001"]
    assert docs[0].to_dict()["status"] == "received"
