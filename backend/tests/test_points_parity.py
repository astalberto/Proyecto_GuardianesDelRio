"""Paridad del motor de Gotas XP del backend con el de la app (decisiones D5 y D12).

Corre `firebase/seeds/app/progress_cases.json` contra `ProgressService` con un almacén
en memoria. La app corre el mismo archivo contra `SimulatedProgressRepository` en
`guardianes_del_rio/test/core/data/progress_parity_test.dart`: si un motor cambia
solo, una de las dos pruebas falla.
"""

from __future__ import annotations

from datetime import datetime
from typing import Any

import pytest
from fakes import MemoryProgressStore, golden_cases

from app.services.event_ids import CLIENT_TYPES, check_event_id
from app.services.points_engine import ECUADOR
from app.services.progress import EventResult, ProgressService

FIXTURE = golden_cases()
CASES = FIXTURE["cases"]
STEPS = [(case, step) for case in CASES for step in case["steps"]]
GAME_ACTIVITIES = {step["refId"] for _, step in STEPS if step["type"] == "game_completed"}


def at(text: str) -> datetime:
    """Las horas del archivo son locales; en el servidor, hora de Ecuador."""
    return datetime.fromisoformat(text).replace(tzinfo=ECUADOR)


def timeline(case: dict[str, Any]) -> list[tuple[str, dict[str, Any]]]:
    """Pasos y comprobaciones en orden de hora; a la misma hora, primero el paso."""
    items = [("step", step) for step in case["steps"]] + [("check", check) for check in case["checks"]]
    return sorted(items, key=lambda item: (item[1]["at"], item[0] == "check"))


def summary_view(summary: dict[str, Any]) -> dict[str, Any]:
    """El resumen del servidor con las claves del archivo de casos."""
    return {
        "totalPoints": summary["totalPoints"],
        "level": summary["level"]["number"],
        "nextMinPoints": summary["level"]["nextMinPoints"],
        "repeats": {"earnedToday": summary["repeats"]["earnedToday"], "dailyCap": summary["repeats"]["dailyCap"]},
        "streakDays": summary["streakDays"],
        "lessonsCompleted": summary["lessonsCompleted"],
        "quizzesCompleted": summary["quizzesCompleted"],
        "gamesCompleted": summary["gamesCompleted"],
        "missionsCompleted": summary["missionsCompleted"],
        "badges": {badge["id"]: badge["state"] for badge in summary["badges"]},
        "missions": {
            mission["ruleId"]: {"id": mission["id"], "current": mission["current"], "completed": mission["completed"]}
            for mission in summary["missions"]
        },
    }


def result_view(result: EventResult) -> dict[str, Any]:
    return {
        "status": result.status,
        "pointsAwarded": result.points_awarded,
        "totalPoints": result.total_points,
        "level": result.level,
        "newBadgeIds": result.new_badges,
        "completedMissionIds": result.completed_missions,
    }


def assert_matches(actual: dict[str, Any], expected: dict[str, Any], where: str) -> None:
    """Compara solo lo que el caso pide (las expectativas son parciales)."""
    for key, value in expected.items():
        assert key in actual, f"{where}: falta {key}"
        if isinstance(value, dict):
            assert_matches(actual[key], value, f"{where}.{key}")
        else:
            assert actual[key] == value, f"{where}.{key}: {actual[key]!r} en vez de {value!r}"


def test_the_fixture_is_well_formed() -> None:
    assert CASES, "No hay casos"
    for case in CASES:
        times = [step["at"] for step in case["steps"]]
        assert times == sorted(times), f"{case['name']}: los pasos deben ir en orden de hora"
        assert case["checks"], f"{case['name']}: sin comprobaciones"


@pytest.mark.parametrize("case", CASES, ids=[case["name"] for case in CASES])
def test_the_backend_engine_gives_the_expected_progress(case: dict[str, Any]) -> None:
    store = MemoryProgressStore(FIXTURE["rules"], activities=GAME_ACTIVITIES)
    service = ProgressService(store)
    uid = case["uid"]
    for kind, item in timeline(case):
        now = at(item["at"])
        where = f"{case['name']} @ {item['at']}"
        if kind == "step":
            result = service.submit(
                uid=uid,
                event_id=item["id"],
                event_type=item["type"],
                ref_id=item["refId"],
                payload=item.get("payload", {}),
                client_created_at=now,
                now=now,
            )
            if "result" in item:
                assert_matches(result_view(result), item["result"], where)
        else:
            assert_matches(summary_view(service.refresh(uid=uid, now=now)), item["expect"], where)


@pytest.mark.parametrize(("case", "step"), STEPS, ids=[step["id"] for _, step in STEPS])
def test_the_validator_accepts_the_id_the_app_builds(case: dict[str, Any], step: dict[str, Any]) -> None:
    problem = check_event_id(
        uid=case["uid"], event_type=step["type"], ref_id=step["refId"], event_id=step["id"], now=at(step["at"])
    )
    assert problem is None


@pytest.mark.parametrize(("case", "step"), STEPS, ids=[step["id"] for _, step in STEPS])
def test_the_validator_rejects_mutated_ids(case: dict[str, Any], step: dict[str, Any]) -> None:
    uid, event_id = case["uid"], step["id"]
    variants = {
        "otro uid": event_id.replace(f"{uid}_", "otro_", 1),
        "un segmento de más": f"{event_id}_x",
    }
    if CLIENT_TYPES[step["type"]]:
        variants["sin fecha"] = event_id.rsplit("_", 1)[0]
    else:
        variants["con fecha"] = f"{event_id}_20261118"
    for why, variant in variants.items():
        problem = check_event_id(
            uid=uid, event_type=step["type"], ref_id=step["refId"], event_id=variant, now=at(step["at"])
        )
        assert problem is not None, f"{why}: {variant}"


@pytest.mark.parametrize("bad", FIXTURE["invalidIds"], ids=[bad["why"] for bad in FIXTURE["invalidIds"]])
def test_the_validator_rejects_ids_the_app_never_builds(bad: dict[str, Any]) -> None:
    problem = check_event_id(
        uid=bad["uid"], event_type=bad["type"], ref_id=bad["refId"], event_id=bad["id"], now=at(bad["at"])
    )
    assert problem is not None
