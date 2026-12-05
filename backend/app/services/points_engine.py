"""Motor de Gotas XP (ADR-0022). Puro: sin Firestore ni reloj.

Es un pliegue: `apply()` suma un evento a un estado pequeño y `snapshot()` arma el
resumen con la forma de `PlayerProgress`. Reproduce la semántica de
`SimulatedProgressRepository` de la app (modo local), que recorre todos los eventos;
`firebase/seeds/app/progress_cases.json` comprueba que los dos den lo mismo.

Los días se cuentan en hora de Ecuador (UTC−5, sin horario de verano) y los puntos
cuentan en el día en que se procesa el evento, como en la app.
"""

from __future__ import annotations

from dataclasses import dataclass, field
from datetime import date, datetime, timedelta, timezone
from typing import Any

ECUADOR = timezone(timedelta(hours=-5))
MISSION_COMPLETED = "mission_completed"
#: Eventos que no avanzan la racha: los registra el backend por algo que hizo otra
#: persona (ADR-0030). Coincide con `event_ids.SERVER_TYPES`.
NO_STREAK_TYPES = frozenset({"report_approved"})


def day_key(day: date) -> str:
    return f"{day.year:04d}{day.month:02d}{day.day:02d}"


def local_day(now: datetime) -> date:
    return now.astimezone(ECUADOR).date()


@dataclass(frozen=True)
class Level:
    number: int
    name: str
    min_points: int
    #: Qué significa llegar a este nivel (ADR-0036). Se muestra tal cual.
    description: str = ""


@dataclass(frozen=True)
class BadgeRule:
    id: str
    name: str
    description: str
    icon: str
    coming_soon: bool = False
    event_type: str | None = None
    ref_id: str | None = None
    count: int | None = None
    points_threshold: int | None = None
    #: Se gana al llegar a este nivel (insignia de hito, ADR-0036).
    level: int | None = None


@dataclass(frozen=True)
class RepeatCap:
    """Tope diario de Gotas XP por repetir contenido (D9, ADR-0036).

    La primera vez de cada `refId` suma siempre; repetir un tipo de `event_types`
    suma hasta `daily` Gotas XP por día, sumando todas las repeticiones del día.
    """

    daily: int
    event_types: tuple[str, ...]


@dataclass(frozen=True)
class MissionRule:
    id: str
    cadence: str  # daily · weekly · special
    title: str
    description: str
    event_type: str
    count: int
    reward_points: int
    ref_id: str | None = None


@dataclass(frozen=True)
class Rules:
    """Valores provisionales de D6, de `config/gamification` (misma forma que gamification.json)."""

    points: dict[str, int]
    levels: list[Level]
    badges: list[BadgeRule]
    missions: list[MissionRule]
    #: Contenido que da Gotas XP la primera vez que se consulta: `{refId: contentType}`
    #: (ADR-0027). Lo deriva `export_app_content.py` de `priority: high`.
    content_rewards: dict[str, str] = field(default_factory=dict)
    #: Sin tope, repetir suma siempre lo del tipo.
    repeat_cap: RepeatCap | None = None

    @classmethod
    def from_json(cls, data: dict[str, Any]) -> Rules:
        levels = sorted(
            (
                Level(level["level"], level["name"], level["minPoints"], level.get("description", ""))
                for level in data["levels"]
            ),
            key=lambda level: level.min_points,
        )
        if not levels:
            raise ValueError("Las reglas necesitan al menos un nivel")
        badges = []
        for badge in data["badges"]:
            rule = badge.get("rule") or {}
            badges.append(
                BadgeRule(
                    id=badge["id"],
                    name=badge["name"],
                    description=badge["description"],
                    icon=badge["icon"],
                    coming_soon=badge.get("comingSoon") is True,
                    event_type=rule.get("eventType"),
                    ref_id=rule.get("refId"),
                    count=rule.get("count"),
                    points_threshold=rule.get("pointsThreshold"),
                    level=rule.get("level"),
                )
            )
        missions = [
            MissionRule(
                id=mission["id"],
                cadence=mission["kind"] if mission["kind"] in ("daily", "weekly") else "special",
                title=mission["title"],
                description=mission["description"],
                event_type=mission["goal"]["eventType"],
                ref_id=mission["goal"].get("refId"),
                count=mission["goal"]["count"],
                reward_points=mission["rewardPoints"],
            )
            for mission in data["missions"]
        ]
        cap = data.get("repeatCap")
        return cls(
            points=dict(data["points"]),
            levels=levels,
            badges=badges,
            missions=missions,
            content_rewards=dict(data.get("contentRewards") or {}),
            repeat_cap=RepeatCap(int(cap["daily"]), tuple(cap["eventTypes"])) if cap else None,
        )


@dataclass
class State:
    """Lo que el motor necesita recordar. Se guarda en `progress/{uid}.state`."""

    total_points: int = 0
    counts: dict[str, int] = field(default_factory=dict)
    refs: dict[str, list[str]] = field(default_factory=dict)
    streak_last_day: str | None = None
    streak_run: int = 0
    missions: dict[str, dict[str, Any]] = field(default_factory=dict)
    #: Gotas XP de repeticiones en `repeat_day`, para el tope diario.
    repeat_day: str | None = None
    repeat_points: int = 0

    def to_json(self) -> dict[str, Any]:
        return {
            "totalPoints": self.total_points,
            "counts": dict(self.counts),
            "refs": {kind: list(values) for kind, values in self.refs.items()},
            "streak": {"lastDay": self.streak_last_day, "run": self.streak_run},
            "missions": {rule: dict(window) for rule, window in self.missions.items()},
            "repeat": {"day": self.repeat_day, "points": self.repeat_points},
        }

    @classmethod
    def from_json(cls, data: dict[str, Any] | None) -> State:
        if not data:
            return cls()
        streak = data.get("streak") or {}
        repeat = data.get("repeat") or {}
        return cls(
            total_points=data.get("totalPoints", 0),
            counts=dict(data.get("counts") or {}),
            refs={kind: list(values) for kind, values in (data.get("refs") or {}).items()},
            streak_last_day=streak.get("lastDay"),
            streak_run=streak.get("run", 0),
            missions={rule: dict(window) for rule, window in (data.get("missions") or {}).items()},
            repeat_day=repeat.get("day"),
            repeat_points=repeat.get("points", 0),
        )


@dataclass(frozen=True)
class RecordedEvent:
    """Un evento ya procesado, tal como se guarda en `progress_events/{id}`."""

    id: str
    type: str
    ref_id: str
    day: str
    points: int


@dataclass(frozen=True)
class Outcome:
    """Resultado de procesar un evento nuevo (API_CONTRACTS §3.4)."""

    state: State
    events: list[RecordedEvent]  # el evento y las misiones que completó
    points_awarded: int
    total_points: int
    level: int
    new_badge_ids: list[str]
    completed_mission_ids: list[str]


def _mission_window(rule: MissionRule, today: date) -> tuple[date, date, str]:
    if rule.cadence == "daily":
        return today, today + timedelta(days=1), f"{rule.id}_{day_key(today)}"
    if rule.cadence == "weekly":
        monday = today - timedelta(days=today.weekday())
        return monday, monday + timedelta(days=7), f"{rule.id}_{day_key(monday)}"
    first = today.replace(day=1)
    month = first.month + 2
    end = first.replace(year=first.year + (month - 1) // 12, month=(month - 1) % 12 + 1)
    return first, end, rule.id


def _record(state: State, rules: Rules, event: RecordedEvent, today: date) -> None:
    state.total_points += event.points
    state.counts[event.type] = state.counts.get(event.type, 0) + 1
    refs = state.refs.setdefault(event.type, [])
    if event.ref_id not in refs:
        refs.append(event.ref_id)
    # La racha cuenta días en que la persona hizo algo; aprobar su reporte lo hace un admin.
    if event.type not in NO_STREAK_TYPES:
        _advance_streak(state, event.day)
    for rule in rules.missions:
        if rule.event_type != event.type or (rule.ref_id is not None and rule.ref_id != event.ref_id):
            continue
        _, _, window = _mission_window(rule, today)
        current = state.missions.get(rule.id)
        if current is None or current.get("window") != window:
            current = {"window": window, "count": 0}
        current["count"] += 1
        state.missions[rule.id] = current


def _advance_streak(state: State, day: str) -> None:
    last = state.streak_last_day
    if last == day:
        return
    if last is not None and day < last:
        return  # el día de proceso nunca retrocede; por si acaso, no rompe la racha
    if last is not None and day_key(datetime.strptime(last, "%Y%m%d").date() + timedelta(days=1)) == day:
        state.streak_run += 1
    else:
        state.streak_run = 1
    state.streak_last_day = day


def snapshot(state: State, rules: Rules, now: datetime) -> dict[str, Any]:
    """Resumen con la forma de `PlayerProgress`, calculado para el momento `now`."""
    today = local_day(now)
    total = state.total_points
    return {
        "totalPoints": total,
        "level": _level(rules, total),
        "levels": [
            {"number": level.number, "name": level.name, "minPoints": level.min_points, "description": level.description}
            for level in rules.levels
        ],
        "repeats": _repeats(state, rules, today),
        "streakDays": _streak(state, today),
        "lessonsCompleted": len(state.refs.get("lesson_completed", [])),
        "quizzesCompleted": state.counts.get("quiz_completed", 0),
        "gamesCompleted": state.counts.get("game_completed", 0),
        "missionsCompleted": state.counts.get(MISSION_COMPLETED, 0),
        "badges": [_badge(state, rule, total, rules) for rule in rules.badges],
        "missions": [_mission(state, rule, today) for rule in rules.missions],
    }


def _level_index(rules: Rules, points: int) -> int:
    index = 0
    for i, level in enumerate(rules.levels):
        if points >= level.min_points:
            index = i
    return index


def _level(rules: Rules, points: int) -> dict[str, Any]:
    index = _level_index(rules, points)
    level = rules.levels[index]
    following = rules.levels[index + 1].min_points if index + 1 < len(rules.levels) else None
    return {
        "number": level.number,
        "name": level.name,
        "minPoints": level.min_points,
        "nextMinPoints": following,
        "description": level.description,
    }


def _repeats(state: State, rules: Rules, today: date) -> dict[str, Any]:
    """Cuánto sumaron hoy las repeticiones y el tope, para explicarlo en la app."""
    cap = rules.repeat_cap
    return {
        "earnedToday": state.repeat_points if state.repeat_day == day_key(today) else 0,
        "dailyCap": cap.daily if cap else None,
        "eventTypes": list(cap.event_types) if cap else [],
    }


def _event_points(state: State, rules: Rules, event_type: str, ref_id: str, day: str) -> tuple[int, int | None]:
    """Gotas XP del evento y, si es una repetición con tope, lo repetido del día después de él.

    Lo nuevo (un `refId` que el tipo todavía no tenía) suma siempre lo del tipo.
    """
    points = rules.points.get(event_type, 0)
    cap = rules.repeat_cap
    if cap is None or event_type not in cap.event_types or ref_id not in state.refs.get(event_type, []):
        return points, None
    used = state.repeat_points if state.repeat_day == day else 0
    points = max(0, min(points, cap.daily - used))
    return points, used + points


def _streak(state: State, today: date) -> int:
    if state.streak_last_day in (day_key(today), day_key(today - timedelta(days=1))):
        return state.streak_run
    return 0


def _distinct_refs(state: State, event_type: str, ref_id: str | None) -> int:
    refs = state.refs.get(event_type, [])
    if ref_id is not None:
        return 1 if ref_id in refs else 0
    return len(refs)


def _badge(state: State, rule: BadgeRule, total: int, rules: Rules) -> dict[str, Any]:
    if rule.coming_soon:
        current, target = 0, 1
    elif rule.points_threshold is not None:
        current, target = total, rule.points_threshold
    elif rule.level is not None:
        current, target = rules.levels[_level_index(rules, total)].number, rule.level
    elif rule.event_type is not None:
        current, target = _distinct_refs(state, rule.event_type, rule.ref_id), rule.count or 1
    else:
        current, target = 0, 1
    if rule.coming_soon:
        badge_state = "comingSoon"
    elif current >= target:
        badge_state = "unlocked"
    elif current > 0:
        badge_state = "inProgress"
    else:
        badge_state = "locked"
    return {
        "id": rule.id,
        "name": rule.name,
        "description": rule.description,
        "iconName": rule.icon,
        "state": badge_state,
        "current": max(0, min(current, target)),
        "target": target,
    }


def _mission(state: State, rule: MissionRule, today: date) -> dict[str, Any]:
    start, end, instance = _mission_window(rule, today)
    window = state.missions.get(rule.id) or {}
    count = window.get("count", 0) if window.get("window") == instance else 0
    mission: dict[str, Any] = {
        "id": instance,
        "ruleId": rule.id,
        "cadence": rule.cadence,
        "title": rule.title,
        "description": rule.description,
        "eventType": rule.event_type,
        "rewardPoints": rule.reward_points,
        "current": max(0, min(count, rule.count)),
        "target": rule.count,
        "completed": instance in state.refs.get(MISSION_COMPLETED, []),
        "startsAt": datetime.combine(start, datetime.min.time(), ECUADOR).isoformat(),
        "endsAt": datetime.combine(end, datetime.min.time(), ECUADOR).isoformat(),
    }
    if rule.ref_id is not None:
        mission["refId"] = rule.ref_id
    return mission


def apply(state: State, rules: Rules, *, uid: str, event_id: str, event_type: str, ref_id: str, now: datetime) -> Outcome:
    """Suma un evento **nuevo** (el duplicado lo descarta antes el repositorio).

    Igual que la app: los puntos del tipo (con el tope diario si es una repetición,
    ADR-0036), y cada misión que este evento completa suma su recompensa con un
    `mission_completed` derivado de ID determinista.
    """
    today = local_day(now)
    day = day_key(today)
    before = snapshot(state, rules, now)
    after_state = State.from_json(state.to_json())

    points, repeated = _event_points(state, rules, event_type, ref_id, day)
    recorded = [RecordedEvent(event_id, event_type, ref_id, day, points)]
    _record(after_state, rules, recorded[0], today)
    if repeated is not None:
        after_state.repeat_day, after_state.repeat_points = day, repeated

    missions_before = {mission["id"]: mission["completed"] for mission in before["missions"]}
    mission_points = 0
    completed: list[str] = []
    for mission in snapshot(after_state, rules, now)["missions"]:
        if missions_before.get(mission["id"]) or mission["current"] < mission["target"]:
            continue
        mission_points += mission["rewardPoints"]
        completed.append(mission["id"])
        recorded.append(
            RecordedEvent(f"{uid}_{mission['id']}_mission_completed", MISSION_COMPLETED, mission["id"], day, mission["rewardPoints"])
        )
    for derived in recorded[1:]:
        _record(after_state, rules, derived, today)

    after = snapshot(after_state, rules, now)
    unlocked_before = {badge["id"] for badge in before["badges"] if badge["state"] == "unlocked"}
    return Outcome(
        state=after_state,
        events=recorded,
        points_awarded=points + mission_points,
        total_points=after["totalPoints"],
        level=after["level"]["number"],
        new_badge_ids=[
            badge["id"] for badge in after["badges"] if badge["state"] == "unlocked" and badge["id"] not in unlocked_before
        ],
        completed_mission_ids=completed,
    )
