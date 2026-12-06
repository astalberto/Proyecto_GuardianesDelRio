"""Motor de Gotas XP y servicio de progreso: lo que los casos compartidos no cubren (ADR-0022)."""

from __future__ import annotations

import json
from datetime import UTC, datetime

import pytest
from fakes import REPO, MemoryProgressStore, answers, golden_cases

from app.repositories.firestore_repo import _progress_document
from app.services import points_engine as engine
from app.services.progress import Commit, EventResult, ProgressService, RulesUnavailable

RULES = golden_cases()["rules"]
NOW = datetime(2026, 11, 18, 15, 0, tzinfo=UTC)  # miércoles 18, 10:00 en Ecuador
QUIZ_ID = "u1_leccion-a_quiz_completed_20261118"


def submit_quiz(service: ProgressService, *, day: str = "20261118", now: datetime = NOW) -> EventResult:
    return service.submit(
        uid="u1",
        event_id=f"u1_leccion-a_quiz_completed_{day}",
        event_type="quiz_completed",
        ref_id="leccion-a",
        payload=answers("leccion-a"),
        client_created_at=None,
        now=now,
    )


def test_the_same_event_twice_awards_points_once() -> None:
    # Prueba obligatoria de idempotencia (CLAUDE.md, convenciones del backend).
    store = MemoryProgressStore(RULES)
    service = ProgressService(store)

    first = submit_quiz(service)
    again = submit_quiz(service)

    assert (first.status, first.points_awarded, first.total_points) == ("processed", 35, 35)
    assert (again.status, again.points_awarded, again.total_points) == ("duplicate", 0, 35)
    assert (again.new_badges, again.completed_missions) == ([], [])
    assert sorted(store.events) == [QUIZ_ID, "u1_trivia-del-dia_20261118_mission_completed"]
    assert store.progress["u1"]["totalPoints"] == 35


def test_a_retried_transaction_still_counts_once() -> None:
    # Firestore puede volver a correr la función de la transacción.
    store = MemoryProgressStore(RULES, retries=2)

    result = submit_quiz(ProgressService(store))

    assert store.decide_runs == 3
    assert result.total_points == 35
    assert store.progress["u1"]["state"]["counts"] == {"quiz_completed": 1, "mission_completed": 1}


def test_apply_does_not_change_the_state_it_receives() -> None:
    rules = engine.Rules.from_json(RULES)
    state = engine.State()
    before = state.to_json()

    engine.apply(state, rules, uid="u1", event_id=QUIZ_ID, event_type="quiz_completed", ref_id="leccion-a", now=NOW)

    assert state.to_json() == before


def test_the_state_survives_a_round_trip() -> None:
    rules = engine.Rules.from_json(RULES)
    outcome = engine.apply(
        engine.State(), rules, uid="u1", event_id=QUIZ_ID, event_type="quiz_completed", ref_id="leccion-a", now=NOW
    )

    restored = engine.State.from_json(outcome.state.to_json())

    assert restored == outcome.state
    assert engine.snapshot(restored, rules, NOW) == engine.snapshot(outcome.state, rules, NOW)


def test_points_count_on_the_processing_day() -> None:
    # Una trivia de ayer que llega hoy (D7) cuenta para la misión de hoy, como en la app.
    result = submit_quiz(ProgressService(MemoryProgressStore(RULES)), day="20261117")

    assert result.completed_missions == ["trivia-del-dia_20261118"]


def test_days_are_counted_in_ecuador_time() -> None:
    late = datetime(2026, 11, 19, 3, 0, tzinfo=UTC)  # en UTC ya es el 19; en Ecuador, las 22:00 del 18

    result = submit_quiz(ProgressService(MemoryProgressStore(RULES)), now=late)

    assert result.completed_missions == ["trivia-del-dia_20261118"]


def test_the_summary_has_the_shape_of_player_progress() -> None:
    summary = ProgressService(MemoryProgressStore(RULES)).refresh(uid="u1", now=NOW)

    assert set(summary) == {
        "totalPoints",
        "level",
        "levels",
        "repeats",
        "streakDays",
        "lessonsCompleted",
        "quizzesCompleted",
        "gamesCompleted",
        "missionsCompleted",
        "badges",
        "missions",
    }
    assert summary["level"] == {
        "number": 1,
        "name": "Arcilla",
        "minPoints": 0,
        "nextMinPoints": 50,
        "description": "El primer paso.",
    }
    assert [(level["number"], level["minPoints"]) for level in summary["levels"]] == [(1, 0), (2, 50), (3, 120)]
    assert summary["repeats"] == {
        "earnedToday": 0,
        "dailyCap": 25,
        "eventTypes": ["question_answered", "quiz_completed", "game_completed"],
    }
    missions = {mission["ruleId"]: mission for mission in summary["missions"]}
    assert (missions["tres-preguntas"]["startsAt"], missions["tres-preguntas"]["endsAt"]) == (
        "2026-11-16T00:00:00-05:00",
        "2026-11-23T00:00:00-05:00",
    )
    assert missions["conoce-el-a"]["refId"] == "leccion-a"
    assert missions["conoce-el-a"]["endsAt"] == "2027-01-01T00:00:00-05:00"
    assert "refId" not in missions["trivia-del-dia"]


def submit_repeat(service: ProgressService, ref_id: str, *, day: str = "20261118") -> EventResult:
    """Una trivia del `day` que llega hoy, el 18: cuenta en el día de proceso."""
    return service.submit(
        uid="u1",
        event_id=f"u1_{ref_id}_quiz_completed_{day}",
        event_type="quiz_completed",
        ref_id=ref_id,
        payload=answers(ref_id),
        client_created_at=None,
        now=NOW,
    )


def test_resending_a_capped_repeat_does_not_use_the_cap_twice() -> None:
    # Idempotencia con el tope diario (ADR-0036): el reenvío es un duplicado y no
    # gasta tope; la repetición siguiente recibe lo que queda.
    store = MemoryProgressStore(RULES)
    service = ProgressService(store)
    for ref_id in ("leccion-a", "leccion-b"):
        submit_repeat(service, ref_id, day="20261117")

    first = submit_repeat(service, "leccion-a")
    again = submit_repeat(service, "leccion-a")
    other = submit_repeat(service, "leccion-b")

    assert (first.status, again.status, other.status) == ("processed", "duplicate", "processed")
    assert (first.points_awarded, again.points_awarded) == (20, 0)  # la misión del día ya se cumplió
    assert other.points_awarded == 5  # 25 de tope menos los 20 de la primera
    assert store.progress["u1"]["state"]["repeat"] == {"day": "20261118", "points": 25}
    assert store.progress["u1"]["repeats"]["earnedToday"] == 25


def test_without_a_cap_repeating_always_awards_the_points() -> None:
    rules = {key: value for key, value in RULES.items() if key != "repeatCap"}
    service = ProgressService(MemoryProgressStore(rules))
    for ref_id in ("leccion-a", "leccion-b"):
        submit_repeat(service, ref_id, day="20261117")

    results = [submit_repeat(service, ref_id) for ref_id in ("leccion-a", "leccion-b")]

    assert [result.points_awarded for result in results] == [20, 20]
    assert service.refresh(uid="u1", now=NOW)["repeats"] == {"earnedToday": 0, "dailyCap": None, "eventTypes": []}


def test_a_level_badge_follows_the_level_not_the_points() -> None:
    rules = engine.Rules.from_json(RULES)
    state = engine.State(total_points=119)

    badges = {badge["id"]: badge for badge in engine.snapshot(state, rules, NOW)["badges"]}
    assert (badges["nivel-hierro"]["state"], badges["nivel-hierro"]["current"]) == ("inProgress", 2)

    state.total_points = 120
    badges = {badge["id"]: badge for badge in engine.snapshot(state, rules, NOW)["badges"]}
    assert (badges["nivel-hierro"]["state"], badges["nivel-hierro"]["current"]) == ("unlocked", 3)


def test_rules_need_at_least_one_level() -> None:
    with pytest.raises(ValueError):
        engine.Rules.from_json({**RULES, "levels": []})


@pytest.mark.parametrize("rules", [None, {}, {"points": {}}], ids=["sin documento", "vacío", "incompleto"])
def test_missing_or_broken_rules_are_reported(rules: dict | None) -> None:
    service = ProgressService(MemoryProgressStore(rules))

    with pytest.raises(RulesUnavailable):
        submit_quiz(service)


def test_rules_are_cached_until_they_expire() -> None:
    clock = [0.0]
    store = MemoryProgressStore(RULES)
    service = ProgressService(store, rules_ttl_seconds=60, monotonic=lambda: clock[0])
    service.rules()

    store.rules = None
    assert service.rules().points["quiz_completed"] == 20

    clock[0] = 61
    with pytest.raises(RulesUnavailable):
        service.rules()


def test_the_progress_document_example_is_what_the_backend_writes() -> None:
    """`progress_summary_example.json` es el contrato con la app: su mapper lee ese
    mismo archivo (`progress_mapper_test.dart`). Si la forma cambia, se regenera con
    lo que escribe `_progress_document` y se revisa el mapper."""
    example = json.loads((REPO / "firebase/seeds/app/progress_summary_example.json").read_text(encoding="utf-8"))
    example.pop("_nota")
    rules = engine.Rules.from_json(RULES)
    outcome = engine.apply(
        engine.State(), rules, uid="u1", event_id=QUIZ_ID, event_type="quiz_completed", ref_id="leccion-a", now=NOW
    )

    written = _progress_document(Commit(outcome.state, engine.snapshot(outcome.state, rules, NOW), outcome.events))
    written.pop("computedAt")

    assert written == example
