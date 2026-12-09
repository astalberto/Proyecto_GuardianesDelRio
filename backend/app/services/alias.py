"""Alias regulado (ADR-0026, decisión 5; SECURITY.md §4).

El alias es lo único de una cuenta que podrían ver otros, y hay adolescentes de 13 a 17:
nunca es el correo ni el nombre de Google. Lo propone el servidor al crear la cuenta
(`POST /me`) y solo lo cambia `PATCH /me`, con estas reglas:

- de 3 a 20 caracteres, con letras, números, espacios, `_` y `-`;
- sin correos, teléfonos ni URLs (el juego de caracteres ya deja fuera `@`, `.` y `/`;
  aquí se atrapan los que quedan: muchos dígitos o un `www`/`http`);
- sin palabras de la lista bloqueada (`app/data/blocked_words.txt`).
"""

from __future__ import annotations

import re
import secrets
import unicodedata
from functools import lru_cache
from pathlib import Path

MIN_LENGTH = 3
MAX_LENGTH = 20

#: Letras latinas (con tildes y ñ), números, espacio, guion bajo y guion.
_ALLOWED = re.compile(r"^[0-9A-Za-zÀ-ÖØ-öø-ÿ _-]+$")
#: Más de 6 dígitos parece un teléfono o un documento.
_MAX_DIGITS = 6
_URL_MARKERS = ("http", "www")
#: Para comparar con la lista: los reemplazos típicos para esquivar el filtro.
_LEET = str.maketrans({"0": "o", "1": "i", "3": "e", "4": "a", "5": "s", "7": "t", "8": "b"})
_SEPARATORS = re.compile(r"[ _-]+")
_BLOCKED_FILE = Path(__file__).resolve().parents[1] / "data" / "blocked_words.txt"

#: Fauna de los ríos y páramos de Loja, para proponer el alias inicial.
_ANIMALS = (
    "Colibrí",
    "Cóndor",
    "Tucán",
    "Nutria",
    "Venado",
    "Puma",
    "Tapir",
    "Gallito de Roca",
    "Pava de Monte",
    "Rana Cristal",
    "Garza",
    "Martín Pescador",
    "Oso de Anteojos",
    "Lobo de Páramo",
)


class InvalidAlias(ValueError):
    """El alias no cumple las reglas; el mensaje dice por qué, en español."""


def normalize(alias: str) -> str:
    """Quita los espacios de los bordes y junta los repetidos."""
    return " ".join(alias.split())


def validate(alias: str) -> str:
    """Devuelve el alias normalizado o lanza `InvalidAlias`."""
    clean = normalize(alias)
    if not MIN_LENGTH <= len(clean) <= MAX_LENGTH:
        raise InvalidAlias(f"El alias debe tener entre {MIN_LENGTH} y {MAX_LENGTH} caracteres")
    if not _ALLOWED.match(clean):
        raise InvalidAlias("Usa solo letras, números, espacios, guion bajo y guion")
    if sum(char.isdigit() for char in clean) > _MAX_DIGITS:
        raise InvalidAlias("El alias no puede parecer un teléfono")
    folded = _fold(clean)
    joined = _SEPARATORS.sub("", folded)
    if any(marker in joined for marker in _URL_MARKERS):
        raise InvalidAlias("El alias no puede ser una dirección web")
    tokens = set(_SEPARATORS.split(folded))
    for word in _blocked_words():
        # Las palabras cortas solo cuentan solas, para no bloquear nombres que las contienen.
        if word in tokens or (len(word) >= 5 and word in joined):
            raise InvalidAlias("Ese alias no está permitido")
    return clean


#: Sorteos antes de rendirse. Fallan 10 de las 126.000 combinaciones, así que no se llega.
_PROPOSE_ATTEMPTS = 20


def propose() -> str:
    """Un alias inicial al azar, como `Colibrí 4821`. Siempre pasa `validate`.

    Con los números leídos como letras (`_LEET`), unas pocas combinaciones forman una
    palabra bloqueada (`Pava de Monte 7450`): esas se descartan y se sortea otra.
    """
    for _ in range(_PROPOSE_ATTEMPTS):
        animal = _ANIMALS[secrets.randbelow(len(_ANIMALS))]
        try:
            return validate(f"{animal} {1000 + secrets.randbelow(9000)}")
        except InvalidAlias:
            continue
    raise RuntimeError("No se pudo proponer un alias válido")


def _fold(text: str) -> str:
    """Minúsculas, sin tildes y sin los reemplazos de `_LEET`."""
    decomposed = unicodedata.normalize("NFKD", text.lower())
    plain = "".join(char for char in decomposed if not unicodedata.combining(char))
    return plain.translate(_LEET)


@lru_cache
def _blocked_words() -> tuple[str, ...]:
    lines = _BLOCKED_FILE.read_text(encoding="utf-8").splitlines()
    words = (_fold(line.strip()) for line in lines if line.strip() and not line.startswith("#"))
    return tuple(sorted({_SEPARATORS.sub("", word) for word in words}))
