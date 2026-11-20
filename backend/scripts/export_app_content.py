"""Genera el contenido que viaja dentro de la app (guardianes_del_rio/assets/content/).

Mientras no exista la sesión de usuario (F0.3) la app no puede leer Firestore, porque las
reglas exigen estar autenticado. Este script deriva sus datos de firebase/seeds/, de modo
que el periódico sigue teniendo un solo origen.

Uso:
    python scripts/export_app_content.py          # escribe los archivos
    python scripts/export_app_content.py --check  # falla si están desactualizados (para CI)

Además de copiar, protege a los lectores:
- nunca incluye `dataQuality` (notas internas);
- rechaza el nombre o la edad exacta de personas menores de edad: el seed solo trae alias y
  rango de edad (CLAUDE.md, regla 7);
- deja solo el nombre de pila de las personas adultas;
- marca los testimonios y las actividades sensibles, que no se muestran en el nivel 1 (plan §2.2);
- de los juegos exporta solo lo que la app usa: nunca las respuestas de los quizzes del periódico.
"""

from __future__ import annotations

import argparse
import itertools
import json
import math
import re
import sys
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parents[2]
SEEDS = ROOT / "firebase" / "seeds"
OUTPUT = ROOT / "guardianes_del_rio" / "assets" / "content"

LOJA_BBOX = {"lat": (-4.10, -3.88), "lng": (-79.28, -79.15)}
FULL_NAME_TO_FIRST_NAME = {"Katherine Ruiz": "Katherine", "Wilson Cabrera": "Wilson"}
SENSITIVE_TEXT = re.compile(
    r"insegur|delincu|\brobos?\b|roban|asalt|droga|miedo|peligr|\bnoche\b|otro lado que haya más gente",
    re.IGNORECASE,
)
TOXIC_SPECIES = re.compile(r"cicuta|ricino|higuerilla", re.IGNORECASE)
SECTION_FIELDS = ("id", "title", "kicker", "subtitle", "paragraphs", "items")
GAME_TYPES = {
    "quiz",
    "true_false",
    "word_search",
    "crossword",
    "open_questions",
    "maze",
    "spot_the_errors",
    "match_lines",
    "visual_challenge",
    "river_cleaner",
}
# Actividades que se juegan con una adaptación escrita en el overlay (`play`), porque en el
# periódico dependen de una ilustración o de respuestas abiertas (ADR-0024).
PLAY_TYPES = {"open_questions", "maze", "spot_the_errors", "match_lines", "visual_challenge", "river_cleaner"}
ROUND_MODES = {"find", "color", "choose"}
DIFFICULTIES = {"easy", "medium"}
READING_TYPES = {"comic", "story", "joke", "fun_fact"}
MINOR_AGE_RANGES = {"child", "teen"}
Json = dict[str, Any]

# Forma del contenido de la app (sectores y juegos). Va en cada documento, en el
# contenido empaquetado y en Firestore: la app solo confía en Firestore si coincide
# con lo empaquetado (ADR-0021). Súbela cuando cambie la forma.
SCHEMA_VERSION = 2


class ContentError(Exception):
    """Un archivo del seed no se puede leer. Se informa con su ruta, sin traceback."""


def _display(path: Path) -> str:
    return path.relative_to(ROOT).as_posix() if path.is_relative_to(ROOT) else str(path)


def load_json(path: Path) -> Any:
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except FileNotFoundError:
        raise ContentError(f"{_display(path)}: no existe") from None
    except UnicodeDecodeError:
        raise ContentError(f"{_display(path)}: no está en UTF-8") from None
    except json.JSONDecodeError as exc:
        raise ContentError(
            f"{_display(path)}: JSON mal formado en la línea {exc.lineno}, columna {exc.colno} ({exc.msg})"
        ) from None


def _is_minor(raw: Json) -> bool:
    age = raw.get("age")
    return raw.get("ageRange") in MINOR_AGE_RANGES or (isinstance(age, int) and age < 18)


def _clean_testimony(raw: Json) -> Json:
    author = raw.get("author")
    testimony: Json = {"quote": raw["quote"]}
    if author:
        testimony["speaker"] = FULL_NAME_TO_FIRST_NAME.get(author, author)
    if raw.get("role") and not _is_minor(raw):
        testimony["role"] = raw["role"]
    if SENSITIVE_TEXT.search(raw["quote"]):
        testimony["sensitive"] = True
    return testimony


def _clean_species(raw: Json) -> Json:
    species = {
        "commonName": raw["commonName"],
        "scientificName": raw.get("scientificName"),
        "kind": raw["kind"],
        "origin": raw.get("origin"),
    }
    if TOXIC_SPECIES.search(raw["commonName"]):
        species["toxic"] = True
    return species


def _issues(sector: Json) -> list[str]:
    found: list[str] = []
    candidates = [*sector.get("issues", []), *sector.get("affectedZones", [])]
    candidates += [entry["label"] for entry in sector.get("problemMap", [])]
    for section in sector.get("sections", []):
        candidates += section.get("issues", [])
    for issue in candidates:
        if issue not in found:
            found.append(issue)
    return found


def _project(point: tuple[float, float], a: list[float], b: list[float]) -> tuple[float, float, float]:
    """Punto de a-b más cercano a `point`, con su distancia aproximada en metros."""
    cos_lat = math.cos(math.radians(point[1]))
    ax, ay = a[0] * cos_lat, a[1]
    bx, by = b[0] * cos_lat, b[1]
    px, py = point[0] * cos_lat, point[1]
    dx, dy = bx - ax, by - ay
    length = dx * dx + dy * dy
    t = 0.0 if length == 0 else max(0.0, min(1.0, ((px - ax) * dx + (py - ay) * dy) / length))
    x, y = ax + t * dx, ay + t * dy
    return x / cos_lat, y, math.hypot(px - x, py - y) * 111_320


def snap_to_river(anchor: list[float], lines: list[list[list[float]]]) -> tuple[list[float], float]:
    best: tuple[float, float, float] | None = None
    for line in lines:
        for a, b in itertools.pairwise(line):
            candidate = _project((anchor[0], anchor[1]), a, b)
            if best is None or candidate[2] < best[2]:
                best = candidate
    assert best is not None
    return [round(best[0], 5), round(best[1], 5)], best[2]


def build_sector(raw: Json, overlay: Json, geometry: Json) -> Json:
    lines = [line for river in raw["rivers"] for line in geometry["rivers"][river]]
    location, _ = snap_to_river(overlay["anchor"], lines)
    sector: Json = {
        "id": raw["id"],
        "schemaVersion": SCHEMA_VERSION,
        "zoneId": raw["zoneId"],
        "order": raw["order"],
        "name": raw["name"],
        "shortName": overlay["shortName"],
        "headline": raw["headline"],
        "rivers": raw["rivers"],
        "location": {"lng": location[0], "lat": location[1]},
        "topics": overlay["topics"],
        "summary": overlay["summary"],
        "funFact": overlay["funFact"],
        "careTip": overlay["careTip"],
        "sections": [
            {field: section[field] for field in SECTION_FIELDS if section.get(field)}
            for section in raw.get("sections", [])
        ],
        "news": raw.get("news", []),
        "coverage": raw["services"]["coverage"],
        "landmarks": raw["services"].get("landmarks", []),
        "species": [_clean_species(species) for species in raw.get("species", [])],
        "testimonies": [_clean_testimony(testimony) for testimony in raw.get("testimonies", [])],
        "issues": _issues(raw),
    }
    for optional in ("waterTreatment", "rainfallEvent"):
        if raw.get(optional):
            sector[optional] = raw[optional]
    return sector


def build_activity(raw: Json, overlay: Json) -> Json:
    text = overlay.get(raw["id"], {})
    activity: Json = {"id": raw["id"], "type": raw["type"], "title": text.get("title", raw["title"])}
    for field in ("subtitle", "instructions"):
        if raw.get(field):
            activity[field] = raw[field]
    # Una adaptación sin ilustración no puede pedir "observa las ilustraciones" (ADR-0024).
    if text.get("instructions"):
        activity["instructions"] = text["instructions"]
    for field in ("description", "lessonId", "difficulty", "play"):
        if text.get(field):
            activity[field] = text[field]
    if raw.get("requiresImage"):
        activity["requiresImage"] = True
    if raw["type"] == "word_search":
        activity["words"] = raw["words"]
        activity["grid"] = raw["grid"]
    elif raw["type"] == "crossword":
        activity["clues"] = raw["clues"]
    written = [raw["title"], raw.get("subtitle") or "", raw.get("instructions") or "", *raw.get("lines", [])]
    if SENSITIVE_TEXT.search(" ".join(written)):
        activity["sensitive"] = True
    return activity


def build_game(raw: Json, overlay: Json) -> Json:
    game: Json = {
        "id": raw["id"],
        "schemaVersion": SCHEMA_VERSION,
        "zoneId": raw["zoneId"],
        "title": raw["title"],
        "activities": [build_activity(activity, overlay) for activity in raw["activities"]],
    }
    if raw.get("closingPhrase"):
        game["closingPhrase"] = raw["closingPhrase"]
    return game


def build_app_game(raw: Json) -> Json:
    """Juego propio de la app (`app/app_games.json`): sin zona y destacado en la Zona de juegos."""
    fields = ("id", "type", "title", "description", "instructions", "difficulty", "play")
    return {
        "id": raw["id"],
        "schemaVersion": SCHEMA_VERSION,
        "title": raw["title"],
        "featured": True,
        "activities": [{k: activity[k] for k in fields if activity.get(k)} for activity in raw["activities"]],
    }


def build_all(seeds: Path | None = None) -> dict[str, Any]:
    """Arma el contenido de la app desde la carpeta del seed (por defecto, firebase/seeds/)."""
    seeds = seeds or SEEDS
    app_seeds = seeds / "app"
    geometry = load_json(app_seeds / "river_geometry.json")
    overlays = load_json(app_seeds / "sector_overlay.json")
    raw_sectors = [load_json(path) for path in sorted((seeds / "sectors").glob("*.json"))]
    sectors = sorted(
        (build_sector(raw, overlays[raw["id"]], geometry) for raw in raw_sectors),
        key=lambda sector: sector["id"],
    )
    rivers = [
        {**river, "course": geometry["rivers"][river["id"]]}
        for river in load_json(app_seeds / "rivers.json")
    ]
    gamification = {k: v for k, v in load_json(app_seeds / "gamification.json").items() if not k.startswith("_")}
    game_overlay = {k: v for k, v in load_json(app_seeds / "game_overlay.json").items() if not k.startswith("_")}
    app_games_path = app_seeds / "app_games.json"
    app_games = load_json(app_games_path)["games"] if app_games_path.exists() else []
    return {
        "games.json": [
            *(build_game(game, game_overlay) for game in load_json(seeds / "games.json")),
            *(build_app_game(game) for game in app_games),
        ],
        "sectors.json": sectors,
        "rivers.json": {"attribution": geometry["attribution"], "rivers": rivers},
        "gamification.json": gamification,
    }


def validate_games(games: list[Json], seeds: Path | None = None) -> list[str]:
    errors: list[str] = []
    seeds = seeds or SEEDS
    zones = {zone["id"] for zone in load_json(seeds / "zones.json")}
    overlay = {k for k in load_json(seeds / "app" / "game_overlay.json") if not k.startswith("_")}
    seen: set[str] = set()
    for game in games:
        game_id = game["id"]
        if "-" in game_id:
            errors.append(f"{game_id}: el ID de un juego no puede llevar «-» (ADR-0017)")
        zone_id = game.get("zoneId")
        if zone_id is None and not game.get("featured"):
            errors.append(f"{game_id}: falta zoneId (solo los juegos destacados van sin zona)")
        elif zone_id is not None and zone_id not in zones:
            errors.append(f"{game_id}: la zona {zone_id} no existe")
        for activity in game["activities"]:
            activity_id, kind = activity["id"], activity["type"]
            if activity_id in seen:
                errors.append(f"{activity_id}: ID de actividad repetido")
            seen.add(activity_id)
            if not activity_id.startswith(f"{game_id}-"):
                errors.append(f"{activity_id}: debe empezar por «{game_id}-» (ADR-0017)")
            if kind not in GAME_TYPES | READING_TYPES:
                errors.append(f"{activity_id}: tipo desconocido «{kind}»")
            if kind in GAME_TYPES and not activity.get("description"):
                errors.append(f"{activity_id}: falta su texto en app/game_overlay.json")
            if kind == "word_search" and len({len(row) for row in activity["grid"]}) != 1:
                errors.append(f"{activity_id}: las filas de la grilla miden distinto")
            if activity.get("difficulty") not in (None, *DIFFICULTIES):
                errors.append(f"{activity_id}: dificultad desconocida «{activity['difficulty']}»")
            if kind in PLAY_TYPES:
                errors += [f"{activity_id}: {problem}" for problem in _play_problems(kind, activity.get("play"))]
    for activity_id in sorted(overlay - seen):
        errors.append(f"app/game_overlay.json: la actividad {activity_id} no existe")
    return errors


def _play_problems(kind: str, play: Any) -> list[str]:
    """Que la adaptación de una actividad se pueda jugar hasta el final (ADR-0024)."""
    if not isinstance(play, dict):
        return ["falta su adaptación jugable («play») en app/game_overlay.json"]
    if kind in {"open_questions", "spot_the_errors", "visual_challenge"}:
        return _rounds_problems(play.get("rounds"))
    if kind == "match_lines":
        pairs = play.get("pairs") or []
        lefts, rights = [p.get("left") for p in pairs], [p.get("right") for p in pairs]
        if len(pairs) < 2 or not all(lefts) or not all(rights):
            return ["«pairs» necesita al menos 2 parejas con «left» y «right»"]
        if len(set(lefts)) != len(lefts) or len(set(rights)) != len(rights):
            return ["«pairs» repite un texto"]
        return []
    if kind == "maze":
        return _maze_problems(play.get("maze"))
    if kind == "river_cleaner":
        items = play.get("items") or []
        goal = play.get("goal")
        if not isinstance(goal, int) or isinstance(goal, bool) or goal < 1:
            return ["«goal» debe ser un número entero positivo"]
        if not any(item.get("trash") for item in items) or all(item.get("trash") for item in items):
            return ["«items» necesita basura y también algo que sea parte del río"]
        return []
    return []


def _rounds_problems(rounds: Any) -> list[str]:
    if not isinstance(rounds, list) or not rounds:
        return ["«rounds» debe ser una lista con al menos una ronda"]
    problems: list[str] = []
    for i, round_ in enumerate(rounds, start=1):
        options = round_.get("options") or []
        if round_.get("mode") not in ROUND_MODES:
            problems.append(f"ronda {i}: «mode» debe ser uno de {sorted(ROUND_MODES)}")
        if not round_.get("prompt") or len(options) < 2 or not all(o.get("text") for o in options):
            problems.append(f"ronda {i}: necesita «prompt» y al menos 2 opciones con texto")
        elif not any(o.get("correct") for o in options):
            problems.append(f"ronda {i}: ninguna opción es correcta")
    return problems


def _maze_problems(rows: Any) -> list[str]:
    if not isinstance(rows, list) or not rows or len({len(row) for row in rows}) != 1:
        return ["«maze» debe ser una lista de filas del mismo largo"]
    cells = {(r, c): ch for r, row in enumerate(rows) for c, ch in enumerate(row)}
    if set(cells.values()) - set("SG#T."):
        return ["«maze» solo admite S, G, #, T y ."]
    starts = [p for p, ch in cells.items() if ch == "S"]
    goals = [p for p, ch in cells.items() if ch == "G"]
    if len(starts) != 1 or len(goals) != 1:
        return ["«maze» necesita exactamente una S (inicio) y una G (meta)"]
    seen, pending = {starts[0]}, [starts[0]]
    while pending:
        r, c = pending.pop()
        for step in ((r + 1, c), (r - 1, c), (r, c + 1), (r, c - 1)):
            if cells.get(step, "#") != "#" and step not in seen:
                seen.add(step)
                pending.append(step)
    return [] if goals[0] in seen else ["el laberinto no tiene salida de S a G"]


def validate_minors(raw_sectors: list[Json]) -> list[str]:
    """El seed solo admite alias y rango de edad para las personas menores de edad."""
    errors: list[str] = []
    for sector in raw_sectors:
        for testimony in sector.get("testimonies", []):
            age = testimony.get("age")
            if age is not None and (isinstance(age, bool) or not isinstance(age, int)):
                # "12" o 12.0 se saltarían la regla de menores (CLAUDE.md, regla 7).
                errors.append(f"{sector['id']}: la edad de un testimonio debe ser un número entero, no {age!r}")
            elif isinstance(age, int) and age < 18:
                errors.append(f"{sector['id']}: un testimonio de menor lleva edad exacta; usa alias y ageRange")
            elif testimony.get("ageRange") in MINOR_AGE_RANGES and not testimony.get("author"):
                errors.append(f"{sector['id']}: un testimonio de menor necesita un alias en author")
    return errors


def validate(content: dict[str, Any], seeds: Path | None = None) -> list[str]:
    seeds = seeds or SEEDS
    raw_sectors = [load_json(path) for path in sorted((seeds / "sectors").glob("*.json"))]
    errors: list[str] = [*validate_games(content["games.json"], seeds), *validate_minors(raw_sectors)]
    if "dataQuality" in json.dumps(content, ensure_ascii=False):
        errors.append("El contenido de la app no puede incluir «dataQuality»")
    for sector in content["sectors.json"]:
        lat, lng = sector["location"]["lat"], sector["location"]["lng"]
        if not (LOJA_BBOX["lat"][0] <= lat <= LOJA_BBOX["lat"][1] and LOJA_BBOX["lng"][0] <= lng <= LOJA_BBOX["lng"][1]):
            errors.append(f"{sector['id']}: ubicación fuera de Loja ({lat}, {lng})")
        for sentence in re.split(r"(?<=[.!?])\s+", sector["summary"]):
            if len(sentence.split()) > 16:
                errors.append(f"{sector['id']}: frase de nivel 1 demasiado larga: {sentence}")
    return errors


def serialize(value: Any) -> str:
    return json.dumps(value, ensure_ascii=False, separators=(",", ":")) + "\n"


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="No escribe: falla si los archivos difieren")
    args = parser.parse_args()

    for stream in (sys.stdout, sys.stderr):
        if hasattr(stream, "reconfigure"):
            stream.reconfigure(errors="replace")

    try:
        content = build_all()
        errors = validate(content)
    except ContentError as exc:
        content, errors = {}, [str(exc)]
    if errors:
        print("El contenido tiene errores, no se generó nada:")
        for error in errors:
            print("  -", error)
        sys.exit(1)

    stale = []
    for name, value in content.items():
        path = OUTPUT / name
        if args.check:
            if not path.exists() or path.read_text(encoding="utf-8") != serialize(value):
                stale.append(name)
            continue
        if path.exists() and path.read_text(encoding="utf-8") == serialize(value):
            continue
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(serialize(value), encoding="utf-8", newline="\n")
        print(f"{name}: {path.stat().st_size / 1024:.1f} KiB")
    if stale:
        print("Desactualizados (corre export_app_content.py):", ", ".join(stale))
        sys.exit(1)


if __name__ == "__main__":
    main()
