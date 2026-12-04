"""Contra el emulador: `alerts/` y `config/flood_watch` con Firestore real (ADR-0031).

Se salta sin el emulador. Desde `firebase/` (en Windows, con barras invertidas):

    firebase emulators:exec --only auth,firestore --project demo-guardianes "cd ../backend && .venv/Scripts/python -m pytest -m emulator"
"""

from __future__ import annotations

import os
import uuid

import pytest
from google.auth.credentials import AnonymousCredentials
from google.cloud import firestore
from test_flood_watch import NOW, FakeProvider, RecordingMessenger, config

from app.repositories.firestore_alerts import FirestoreAlertStore
from app.services.flood_watch import FloodWatchService

pytestmark = [
    pytest.mark.emulator,
    pytest.mark.skipif(not os.environ.get("FIRESTORE_EMULATOR_HOST"), reason="Necesita el emulador de Firestore"),
]

PROJECT = os.environ.get("GCLOUD_PROJECT", "demo-guardianes")


def test_creates_the_alert_once_in_firestore() -> None:
    db = firestore.Client(project=PROJECT, credentials=AnonymousCredentials())
    db.document("config/flood_watch").set(config())
    store = FirestoreAlertStore(db)
    messenger = RecordingMessenger()
    service = FloodWatchService(FakeProvider({620783441: 40.0}), store, messenger)
    alert_id = "20261203_malacatos-centro_warning"
    db.document(f"alerts/{alert_id}").delete()

    service.check(NOW)
    service.check(NOW)

    saved = db.document(f"alerts/{alert_id}").get().to_dict()
    assert saved["level"] == "warning" and saved["source"] == "geoglows"
    assert len(messenger.sent) == 1
    assert store.exists(alert_id) and not store.exists(f"nada-{uuid.uuid4().hex}")
