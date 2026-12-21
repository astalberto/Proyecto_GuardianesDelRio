"""Dos eventos a la vez de la misma cuenta: la transacción se repite con una espera al azar (ADR-0022).

Aquí el choque es simulado; el de verdad lo prueba `test_emulator.py`.
"""

from __future__ import annotations

from typing import Any

import pytest
from google.api_core.exceptions import Aborted

from app.repositories import firestore_repo
from app.repositories.firestore_repo import TRANSACTION_ATTEMPTS, FirestoreProgressStore


class FakeClient:
    """Cuenta las transacciones que se abren; cada una lleva un solo intento del SDK."""

    def __init__(self) -> None:
        self.opened: list[int] = []

    def transaction(self, *, max_attempts: int) -> object:
        self.opened.append(max_attempts)
        return object()


@pytest.fixture
def client() -> FakeClient:
    return FakeClient()


@pytest.fixture
def waits() -> list[float]:
    return []


@pytest.fixture
def store(client: FakeClient, waits: list[float]) -> FirestoreProgressStore:
    return FirestoreProgressStore(client, sleep=waits.append)  # type: ignore[arg-type]


def _transactional(monkeypatch: pytest.MonkeyPatch, *outcomes: Any) -> None:
    """Reemplaza el `transactional` del SDK: cada llamada da o lanza lo siguiente de `outcomes`."""
    pending = iter(outcomes)

    def call(_: object) -> Any:
        outcome = next(pending)
        if isinstance(outcome, Exception):
            raise outcome
        return outcome

    monkeypatch.setattr(firestore_repo.firestore, "transactional", lambda run: call)


def _commit_collision() -> ValueError:
    """Lo que lanza el SDK cuando el choque aparece al confirmar."""
    error = ValueError("Failed to commit transaction in 1 attempts.")
    error.__cause__ = Aborted("choque")
    return error


def test_a_collision_is_retried_after_a_random_wait(
    store: FirestoreProgressStore, client: FakeClient, waits: list[float], monkeypatch: pytest.MonkeyPatch
) -> None:
    monkeypatch.setattr(firestore_repo.random, "uniform", lambda low, high: high)
    _transactional(monkeypatch, _commit_collision(), Aborted("choque al leer"), "guardado")

    assert store._in_transaction(lambda transaction: None) == "guardado"
    assert client.opened == [1, 1, 1]
    assert waits == [0.1, 0.2]


def test_it_gives_up_after_the_last_attempt(
    store: FirestoreProgressStore, client: FakeClient, waits: list[float], monkeypatch: pytest.MonkeyPatch
) -> None:
    _transactional(monkeypatch, *[_commit_collision() for _ in range(TRANSACTION_ATTEMPTS)])

    with pytest.raises(ValueError, match="Failed to commit"):
        store._in_transaction(lambda transaction: None)

    assert len(client.opened) == TRANSACTION_ATTEMPTS
    assert len(waits) == TRANSACTION_ATTEMPTS - 1


def test_an_error_of_the_rules_is_not_a_collision(
    store: FirestoreProgressStore, client: FakeClient, waits: list[float], monkeypatch: pytest.MonkeyPatch
) -> None:
    _transactional(monkeypatch, ValueError("regla mal escrita"))

    with pytest.raises(ValueError, match="regla mal escrita"):
        store._in_transaction(lambda transaction: None)

    assert (len(client.opened), waits) == (1, [])
