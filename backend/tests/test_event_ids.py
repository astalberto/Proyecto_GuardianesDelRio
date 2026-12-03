"""Validación del ID determinista y de su fecha (API_CONTRACTS §3.2, decisión D7)."""

from __future__ import annotations

from datetime import UTC, datetime

import pytest

from app.services.event_ids import check_event_id, server_event_id

NOW = datetime(2026, 11, 18, 15, 0, tzinfo=UTC)  # miércoles 18, 10:00 en Ecuador


def quiz_id_problem(day: str, *, now: datetime = NOW) -> str | None:
    return check_event_id(
        uid="u1",
        event_type="quiz_completed",
        ref_id="leccion-a",
        event_id=f"u1_leccion-a_quiz_completed_{day}",
        now=now,
    )


@pytest.mark.parametrize(
    ("day", "accepted"),
    [("20261111", True), ("20261110", False), ("20261119", True), ("20261120", False)],
    ids=["7 días atrás", "8 días atrás", "1 día adelante", "2 días adelante"],
)
def test_the_date_may_be_up_to_a_week_old_and_one_day_ahead(day: str, accepted: bool) -> None:
    assert (quiz_id_problem(day) is None) is accepted


def test_the_window_uses_the_day_in_ecuador() -> None:
    late = datetime(2026, 11, 19, 3, 0, tzinfo=UTC)  # 22:00 del 18 en Ecuador

    assert quiz_id_problem("20261119", now=late) is None
    assert quiz_id_problem("20261120", now=late) is not None


@pytest.mark.parametrize("event_type", ["mission_completed", "report_approved", "points_granted"])
def test_types_the_app_cannot_send_are_rejected(event_type: str) -> None:
    problem = check_event_id(
        uid="u1", event_type=event_type, ref_id="r1", event_id=f"u1_r1_{event_type}", now=NOW
    )

    assert problem is not None


@pytest.mark.parametrize(
    ("event_type", "ref_id", "event_id"),
    [
        ("lesson_completed", "leccion-a", "u1_leccion-a_lesson_completed_20261118"),
        ("game_completed", "A5", "u1_A5_game_completed_20261118"),
        ("quiz_completed", "a/b", "u1_a/b_quiz_completed_20261118"),
        ("quiz_completed", "leccion-a", "u1_leccion-a_quiz_completed_2026111"),
        ("daily_login", "inicio", "u1_inicio_daily_login_20261118"),
        ("daily_login", "app", "u1_app_daily_login"),
        ("content_viewed", "A1", "u1_A1_content_viewed_20261118"),
    ],
    ids=["lección con fecha", "juego sin actividad", "refId con barra", "fecha corta", "ingreso con otro refId", "ingreso sin fecha", "contenido con fecha"],
)
def test_malformed_ids_are_rejected(event_type: str, ref_id: str, event_id: str) -> None:
    assert check_event_id(uid="u1", event_type=event_type, ref_id=ref_id, event_id=event_id, now=NOW) is not None


def test_a_lesson_is_once_in_a_lifetime() -> None:
    problem = check_event_id(
        uid="u1",
        event_type="lesson_completed",
        ref_id="leccion-a",
        event_id="u1_leccion-a_lesson_completed",
        now=NOW,
    )

    assert problem is None


def test_the_daily_login_is_once_a_day_and_content_once_in_a_lifetime() -> None:
    # ADR-0027
    login = check_event_id(
        uid="u1", event_type="daily_login", ref_id="app", event_id="u1_app_daily_login_20261118", now=NOW
    )
    view = check_event_id(uid="u1", event_type="content_viewed", ref_id="A1", event_id="u1_A1_content_viewed", now=NOW)

    assert (login, view) == (None, None)



def test_server_event_id_has_no_date() -> None:
    assert server_event_id(uid="u1", event_type="report_approved", ref_id="tel_0001") == "u1_tel_0001_report_approved"


@pytest.mark.parametrize(
    ("event_type", "ref_id"),
    [("game_completed", "A5-sopa"), ("report_approved", ""), ("report_approved", "a/b")],
    ids=["tipo-de-la-app", "refid-vacio", "con-barra"],
)
def test_server_event_id_rejects_what_is_not_a_server_event(event_type: str, ref_id: str) -> None:
    with pytest.raises(ValueError):
        server_event_id(uid="u1", event_type=event_type, ref_id=ref_id)
