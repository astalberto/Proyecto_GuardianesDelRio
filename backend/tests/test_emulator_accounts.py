"""Contra el emulador de Firestore: POST /me una sola vez y DELETE /me sin dejar nada (ADR-0026).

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
from app.repositories.firestore_users import FirestoreAccountStore
from app.services.accounts import AccountService

pytestmark = [
    pytest.mark.emulator,
    pytest.mark.skipif(
        not os.environ.get("FIRESTORE_EMULATOR_HOST"),
        reason="Necesita el emulador de Firestore",
    ),
]

PROJECT = os.environ.get("GCLOUD_PROJECT", "demo-guardianes")
NOW = datetime(2026, 12, 3, 15, 0, tzinfo=UTC)


class NoAuth:
    """La cuenta de Auth no importa aquí: se prueba lo que queda en Firestore."""

    def delete_user(self, uid: str) -> None: ...

    def set_role(self, uid: str, role: str) -> bool:
        return True


@pytest.fixture(scope="module")
def db() -> firestore.Client:
    return firestore.Client(project=PROJECT, credentials=AnonymousCredentials())


def _user() -> CurrentUser:
    return CurrentUser(uid=f"e2e-{uuid.uuid4().hex[:12]}", role="user", is_anonymous=False, provider="password")


def _mine(db: firestore.Client, collection: str, uid: str) -> list[str]:
    query = db.collection(collection).where(filter=firestore.FieldFilter("uid", "==", uid))
    return [doc.id for doc in query.stream()]


def test_post_me_twice_keeps_one_profile(db: firestore.Client) -> None:
    user = _user()
    service = AccountService(FirestoreAccountStore(db), NoAuth())

    first = service.ensure(user=user, now=NOW)
    again = service.ensure(user=user, now=NOW)

    assert first.created and not again.created
    assert again.profile == first.profile
    assert db.document(f"users/{user.uid}").get().to_dict()["alias"] == first.profile.alias


def test_delete_me_leaves_nothing_of_that_user(db: firestore.Client) -> None:
    user, other = _user(), _user()
    service = AccountService(FirestoreAccountStore(db), NoAuth())
    for owner in (user, other):
        service.ensure(user=owner, now=NOW)
        db.document(f"progress/{owner.uid}").set({"totalPoints": 30})
        db.document(f"progress_events/{owner.uid}_leccion-a_lesson_completed").set({"uid": owner.uid})
        db.document(f"reports/{owner.uid}_cliente-0001").set({"uid": owner.uid, "status": "received"})

    service.delete(user=user)

    assert not db.document(f"users/{user.uid}").get().exists
    assert not db.document(f"progress/{user.uid}").get().exists
    assert _mine(db, "progress_events", user.uid) == []
    assert _mine(db, "reports", user.uid) == []
    # lo de la otra cuenta no se toca
    assert db.document(f"users/{other.uid}").get().exists
    assert db.document(f"progress/{other.uid}").get().exists
    assert _mine(db, "progress_events", other.uid) == [f"{other.uid}_leccion-a_lesson_completed"]
    assert _mine(db, "reports", other.uid) == [f"{other.uid}_cliente-0001"]
