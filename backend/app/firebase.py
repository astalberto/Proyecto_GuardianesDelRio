"""Conexión a Firebase con el Admin SDK. Lo único del backend que lo inicializa.

Con el Emulator Suite (`FIREBASE_AUTH_EMULATOR_HOST` y `FIRESTORE_EMULATOR_HOST`,
como los define `firebase emulators:exec`) no hace falta ninguna credencial. Fuera de
él, la service account llega por `GOOGLE_APPLICATION_CREDENTIALS` (SECURITY.md §6).
"""

from __future__ import annotations

import os
from functools import lru_cache

import firebase_admin
from google.auth.credentials import AnonymousCredentials
from google.cloud import firestore

from app.config import get_settings


def auth_emulator() -> bool:
    return bool(os.environ.get("FIREBASE_AUTH_EMULATOR_HOST"))


@lru_cache
def get_app() -> firebase_admin.App:
    return firebase_admin.initialize_app(options={"projectId": get_settings().firebase_project_id})


@lru_cache
def get_firestore() -> firestore.Client:
    project = get_settings().firebase_project_id
    if os.environ.get("FIRESTORE_EMULATOR_HOST"):
        return firestore.Client(project=project, credentials=AnonymousCredentials())
    from firebase_admin import firestore as admin_firestore

    return admin_firestore.client(get_app())
