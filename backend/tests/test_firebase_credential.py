"""De dónde sale la service account: `FIREBASE_SERVICE_ACCOUNT` en Render, un archivo en local (SECURITY.md §6)."""

from __future__ import annotations

import json

import pytest
from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric import rsa
from firebase_admin import credentials
from google.auth.exceptions import DefaultCredentialsError

from app.auth import firebase_auth
from app.auth.firebase_auth import current_user
from app.errors import ApiError
from app.firebase import service_account_credential


@pytest.fixture(scope="module")
def service_account() -> dict[str, str]:
    """Una service account con la forma real y una clave generada aquí: no abre ningún proyecto."""
    key = rsa.generate_private_key(public_exponent=65537, key_size=2048)
    pem = key.private_bytes(
        serialization.Encoding.PEM, serialization.PrivateFormat.PKCS8, serialization.NoEncryption()
    )
    return {
        "type": "service_account",
        "project_id": "demo-guardianes",
        "private_key_id": "clave-de-prueba",
        "private_key": pem.decode(),
        "client_email": "api@demo-guardianes.iam.gserviceaccount.com",
        "client_id": "1",
        "token_uri": "https://oauth2.googleapis.com/token",
    }


@pytest.mark.parametrize("indent", [None, 2], ids=["en una línea", "como se descarga"])
def test_the_json_from_the_environment_is_the_credential(service_account: dict[str, str], indent: int | None) -> None:
    credential = service_account_credential(json.dumps(service_account, indent=indent))

    assert isinstance(credential, credentials.Certificate)
    assert credential.project_id == "demo-guardianes"
    assert credential.service_account_email == service_account["client_email"]


@pytest.mark.parametrize("empty", ["", "   \n"])
def test_without_the_variable_the_sdk_looks_for_its_own(empty: str) -> None:
    # None: el Admin SDK usa GOOGLE_APPLICATION_CREDENTIALS, o nada en los emuladores.
    assert service_account_credential(empty) is None


@pytest.mark.parametrize(
    "broken",
    ["{no es json", "[]", '"texto"', '{"type": "authorized_user"}', '{"type": "service_account", "private_key": "x"}'],
    ids=["mal formado", "una lista", "un texto", "otro tipo", "incompleto"],
)
def test_a_broken_value_says_which_variable_without_showing_it(broken: str) -> None:
    with pytest.raises(DefaultCredentialsError) as raised:
        service_account_credential(broken)

    assert "FIREBASE_SERVICE_ACCOUNT" in str(raised.value)
    assert broken not in str(raised.value)
    # Sin la causa: su mensaje o su traza podrían llevar un trozo de la clave al log.
    assert raised.value.__cause__ is None
    assert raised.value.__suppress_context__


def test_a_broken_value_is_the_servers_fault_not_the_sessions(monkeypatch: pytest.MonkeyPatch) -> None:
    # Un 401 haría que la app pidiera entrar otra vez, y no serviría de nada.
    monkeypatch.setattr(firebase_auth, "get_app", lambda: service_account_credential("{no es json"))

    with pytest.raises(ApiError) as raised:
        current_user("Bearer cualquier-token")

    assert (raised.value.status, raised.value.code) == (503, "auth_not_configured")
