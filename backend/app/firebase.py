"""Conexión a Firebase con el Admin SDK. Lo único del backend que lo inicializa.

Con el Emulator Suite (`FIREBASE_AUTH_EMULATOR_HOST` y `FIRESTORE_EMULATOR_HOST`,
como los define `firebase emulators:exec`) no hace falta ninguna credencial. Fuera de
él, la service account llega de una de estas dos formas (SECURITY.md §6):

- `FIREBASE_SERVICE_ACCOUNT`: el contenido del JSON, para Render, que guarda variables.
- `GOOGLE_APPLICATION_CREDENTIALS`: la ruta del archivo, para una computadora y los scripts.
"""

from __future__ import annotations

import json
import os
from functools import lru_cache

import firebase_admin
from firebase_admin import credentials
from google.auth.credentials import AnonymousCredentials
from google.auth.exceptions import DefaultCredentialsError
from google.cloud import firestore

from app.config import get_settings


def auth_emulator() -> bool:
    return bool(os.environ.get("FIREBASE_AUTH_EMULATOR_HOST"))


def service_account_credential(value: str) -> credentials.Certificate | None:
    """La credencial del JSON de `FIREBASE_SERVICE_ACCOUNT`; `None` si no está, y entonces el
    Admin SDK busca `GOOGLE_APPLICATION_CREDENTIALS`.

    Un valor mal pegado es un `DefaultCredentialsError`, que la API responde como 503
    `auth_not_configured`: es un error del servidor, no de la sesión de quien llama. El
    mensaje no repite el valor ni su causa, porque terminarían en el log.
    """
    if not value.strip():
        return None
    try:
        return credentials.Certificate(json.loads(value))
    except (ValueError, OSError):
        raise DefaultCredentialsError(
            "FIREBASE_SERVICE_ACCOUNT no es el JSON de una service account: pega el archivo completo"
        ) from None


@lru_cache
def get_app() -> firebase_admin.App:
    settings = get_settings()
    return firebase_admin.initialize_app(
        service_account_credential(settings.firebase_service_account),
        options={"projectId": settings.firebase_project_id},
    )


@lru_cache
def get_firestore() -> firestore.Client:
    project = get_settings().firebase_project_id
    if os.environ.get("FIRESTORE_EMULATOR_HOST"):
        return firestore.Client(project=project, credentials=AnonymousCredentials())
    from firebase_admin import firestore as admin_firestore

    return admin_firestore.client(get_app())
