"""Reglas del ID determinista de un evento (API_CONTRACTS §3.2, ADR-0022).

`{uid}_{refId}_{type}` y, en los tipos diarios, `_{yyyymmdd}` con la fecha local del
teléfono. La app arma el mismo ID con `ProgressEvent.buildId`;
`firebase/seeds/app/progress_cases.json` comprueba que los dos coincidan.
"""

from __future__ import annotations

import re
from datetime import date, datetime, timedelta

from app.services.points_engine import local_day

#: Tipos que puede enviar la app y si llevan fecha (uno por día) o no (uno en la vida).
CLIENT_TYPES = {
    "lesson_completed": False,
    "question_answered": True,
    "quiz_completed": True,
    "game_completed": True,
    "daily_login": True,
    "content_viewed": False,
}

#: `refId` fijo de `daily_login`: uno por día para toda la app (ADR-0027).
DAILY_LOGIN_REF = "app"

#: Tipos que registra solo el backend (nunca llegan por `POST /events`). Todos son
#: uno en la vida: `{uid}_{refId}_{type}`, sin fecha (ADR-0030).
SERVER_TYPES = frozenset({"report_approved"})

#: Un evento puede esperar sin conexión hasta una semana (decisión D7).
DAYS_BEHIND = 7
DAYS_AHEAD = 1

_DATE = re.compile(r"\d{8}")


def check_event_id(*, uid: str, event_type: str, ref_id: str, event_id: str, now: datetime) -> str | None:
    """Devuelve por qué el ID no vale, o `None` si vale."""
    if event_type not in CLIENT_TYPES:
        return f"el tipo {event_type!r} no lo puede enviar la app"
    if not ref_id or "/" in ref_id or "/" in event_id:
        return "refId vacío o con «/»"
    if event_type == "game_completed" and "-" not in ref_id:
        return "game_completed se registra por actividad: {gameId}-{activityId}"
    if event_type == "daily_login" and ref_id != DAILY_LOGIN_REF:
        return f"daily_login usa el refId «{DAILY_LOGIN_REF}»"
    prefix = f"{uid}_{ref_id}_{event_type}"
    if not CLIENT_TYPES[event_type]:
        return None if event_id == prefix else "el ID no corresponde a este usuario y evento"
    suffix = event_id.removeprefix(f"{prefix}_")
    if suffix == event_id or not _DATE.fullmatch(suffix):
        return "el ID no corresponde a este usuario y evento"
    try:
        event_day = datetime.strptime(suffix, "%Y%m%d").date()
    except ValueError:
        return "la fecha del ID no existe"
    return _check_day(event_day, local_day(now))


def server_event_id(*, uid: str, event_type: str, ref_id: str) -> str:
    """ID de un evento que registra el backend. `ValueError` si el tipo no es de servidor
    o el `refId` no sirve: es un error de programación, no del usuario."""
    if event_type not in SERVER_TYPES:
        raise ValueError(f"{event_type!r} no es un evento de servidor")
    if not uid or not ref_id or "/" in uid or "/" in ref_id:
        raise ValueError("uid o refId vacío o con «/»")
    return f"{uid}_{ref_id}_{event_type}"


def _check_day(event_day: date, today: date) -> str | None:
    if event_day < today - timedelta(days=DAYS_BEHIND):
        return f"el evento tiene más de {DAYS_BEHIND} días"
    if event_day > today + timedelta(days=DAYS_AHEAD):
        return "la fecha del evento está en el futuro"
    return None
