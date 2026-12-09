"""El alias regulado (ADR-0026, decisión 5): lo único de la cuenta que podrían ver otros."""

from __future__ import annotations

import pytest

from app.services import alias


@pytest.mark.parametrize(
    "value",
    [
        "Colibrí 4821",
        "Inti",
        "Río_Zamora",
        "Guardiana-del-Agua",
        "Ñandú",
        "abc",
        "a" * 20,
        "Oso de Anteojos 1234",
        "Calculo",  # "culo" es corta: solo cuenta como palabra suelta
    ],
)
def test_valid_aliases(value: str) -> None:
    assert alias.validate(value) == value


def test_spaces_are_trimmed_and_collapsed() -> None:
    assert alias.validate("  Nube   Azul ") == "Nube Azul"


@pytest.mark.parametrize(
    ("value", "reason"),
    [
        ("ab", "corto"),
        ("a" * 21, "largo"),
        ("   ", "vacío"),
        ("nube@correo.com", "correo"),
        ("mi.alias", "punto"),
        ("hola/mundo", "barra"),
        ("Nube 0991234567", "teléfono"),
        ("www Nube", "web"),
        ("httpNube", "web pegado"),
        ("Nube \U0001f600", "emoji"),
        ("名前です", "otro alfabeto"),
        ("admin", "suplantación"),
        ("Moderador Oficial", "suplantación"),
        ("Guardianes del Río", "suplantación con tilde"),
        ("Mierda", "grosería"),
        ("M1erd4 total", "grosería con números"),
        ("supendejada", "grosería dentro de otra palabra"),
        ("culo", "palabra corta suelta"),
    ],
)
def test_invalid_aliases(value: str, reason: str) -> None:
    with pytest.raises(alias.InvalidAlias):
        alias.validate(value)


def test_propose_draws_again_when_the_number_forms_a_blocked_word(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    # Con los números leídos como letras, «Pava de Monte 7450» contiene una palabra
    # bloqueada: le pasa a 10 de las 126.000 combinaciones posibles.
    with pytest.raises(alias.InvalidAlias):
        alias.validate("Pava de Monte 7450")
    draws = iter([alias._ANIMALS.index("Pava de Monte"), 6450, alias._ANIMALS.index("Garza"), 234])
    monkeypatch.setattr(alias.secrets, "randbelow", lambda _: next(draws))

    assert alias.propose() == "Garza 1234"


def test_a_proposed_alias_always_passes() -> None:
    for _ in range(200):
        proposed = alias.propose()
        assert alias.validate(proposed) == proposed
        assert proposed.rsplit(" ", 1)[1].isdigit()
