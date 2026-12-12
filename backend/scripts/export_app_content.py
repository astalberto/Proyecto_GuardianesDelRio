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
- de los juegos exporta solo lo que la app usa: nunca las respuestas de los quizzes del periódico;
- arma el "Saber más" de cada lección con el texto del periódico que cita, sin copiarlo a mano
  (firebase/seeds/lessons/, ADR-0019);
- solo acepta fotos de ríos con licencia libre, autor, fuente y un peso acotado (ADR-0033);
- cada dato de un reto propio cita el periódico o una fuente oficial del registro
  (app/external_sources.json: solo gob.ec o FAOLEX, ADR-0038);
- empaqueta los tramos de app/flood_watch.json, para que el modo local pida su caudal sin
  el backend (ADR-0039).
"""

from __future__ import annotations

import argparse
import copy
import itertools
import json
import math
import re
import sys
from pathlib import Path
from typing import Any
from urllib.parse import urlparse

ROOT = Path(__file__).resolve().parents[2]
SEEDS = ROOT / "firebase" / "seeds"
OUTPUT = ROOT / "guardianes_del_rio" / "assets" / "content"
APP_DIR = ROOT / "guardianes_del_rio"

# Fotos de los ríos (ADR-0033): licencias que permiten cualquier uso con crédito; NC y ND no.
PHOTO_REQUIRED_FIELDS = ("asset", "alt", "author", "license", "licenseUrl", "sourceUrl")
PHOTO_FIELDS = {*PHOTO_REQUIRED_FIELDS, "changes"}
PHOTO_LICENSE = re.compile(r"^(CC0 1\.0|Dominio público|CC BY(-SA)? \d\.\d)$")
PHOTO_MAX_BYTES = 350 * 1024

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
    "myth_or_fact",
    "report_check",
    "estimate",
    "bridge_unclog",
    "hazard_drain",
    "riverbank",
}
# Lo que la app sabe jugar (ADR-0028). Una actividad del periódico de otro tipo de GAME_TYPES
# se marca con «retired» en app/game_overlay.json, o el contenido no se genera.
APP_PLAYABLE_TYPES = {
    "quiz",
    "true_false",
    "word_search",
    "crossword",
    "river_cleaner",
    "myth_or_fact",
    "report_check",
    "estimate",
    "bridge_unclog",
    "hazard_drain",
    "riverbank",
}
# Los retos que se juegan con los datos de `play` (ADR-0024, ADR-0028 y ADR-0038).
PLAY_TYPES = {"river_cleaner", "myth_or_fact", "report_check", "estimate", "bridge_unclog", "hazard_drain", "riverbank"}
# Clasificar tarjetas en categorías: "Mitos y datos" y "¿Esto se reporta?".
CLASSIFY_TYPES = {"myth_or_fact", "report_check"}
# Fuentes oficiales externas que un reto puede citar además del periódico (ADR-0038): solo
# páginas del Estado ecuatoriano (`gob.ec`) y la base legal de la FAO, que publica las normas.
OFFICIAL_HOST_SUFFIXES = (".gob.ec",)
OFFICIAL_HOSTS = {"faolex.fao.org"}
EXTERNAL_SOURCE_FIELDS = ("id", "publisher", "title", "label", "url", "checked", "supports")
ISO_DATE = re.compile(r"^\d{4}-\d{2}-\d{2}$")
# Qué ofrece la app al terminar un reto de clasificar: "Hacer un reporte".
FOLLOW_UPS = {"report"}
DIFFICULTIES = {"easy", "medium"}
READING_TYPES = {"comic", "story", "joke", "fun_fact"}
MINOR_AGE_RANGES = {"child", "teen"}
LESSON_DIFFICULTIES = {"easy", "medium", "hard"}
QUESTION_TYPES = {"multiple_choice", "true_false"}
# Eventos cuyo refId es una lección: la lección misma o su trivia.
LESSON_EVENTS = {"lesson_completed", "quiz_completed"}
#: Eventos que se repiten (su ID lleva la fecha) y por eso admiten tope diario (ADR-0036). Son
#: los tipos con fecha de `app/services/event_ids.CLIENT_TYPES`, menos `daily_login`.
REPEATABLE_EVENTS = {"question_answered", "quiz_completed", "game_completed"}
#: Único valor de `priority` (y `ecoPriority`): el contenido que da Gotas XP al consultarlo (ADR-0027).
HIGH_PRIORITY = "high"
QUESTION_FIELDS = (
    "id",
    "type",
    "text",
    "options",
    "correctIndex",
    "feedbackCorrect",
    "feedbackWrong",
    "difficulty",
    "tags",
    "source",
)
# Páginas del periódico fuera de los sectores que una lección puede citar (ADR-0019).
PAGES = ("home",)
SENTENCE_END = re.compile(r"(?<=[.!?])\s+")
Json = dict[str, Any]

# Lo que la app usa de cada tramo de `app/flood_watch.json` (ADR-0039).
FLOW_REACH_FIELDS = ("id", "riverId", "label", "geoglowsRiverId", "sectorIds", "thresholds")

# Forma del contenido de la app (sectores, juegos y lecciones). Va en cada documento, en el
# contenido empaquetado y en Firestore: la app solo confía en Firestore si coincide
# con lo empaquetado (ADR-0021). Súbela cuando cambie la forma. 3: los retos de ADR-0028
# (tipos myth_or_fact, report_check y estimate, y el contrarreloj del Limpiador). 4: los retos
# de ADR-0038 (bridge_unclog, hazard_drain y riverbank) y las fuentes oficiales (`sourceUrl`).
SCHEMA_VERSION = 4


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
    for optional in ("priority", "waterTreatment", "rainfallEvent"):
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


def is_retired(activity_id: str, overlay: Json) -> bool:
    """Una actividad del periódico que la app ya no ofrece (ADR-0028)."""
    entry = overlay.get(activity_id)
    return isinstance(entry, dict) and entry.get("retired") is True


def build_game(raw: Json, overlay: Json) -> Json:
    game: Json = {
        "id": raw["id"],
        "schemaVersion": SCHEMA_VERSION,
        "zoneId": raw["zoneId"],
        "title": raw["title"],
        # Las retiradas no llegan a la app ni a Firestore: el backend deja de aceptar su
        # game_completed, porque `activity_enabled` ya no las encuentra.
        "activities": [
            build_activity(activity, overlay) for activity in raw["activities"] if not is_retired(activity["id"], overlay)
        ],
    }
    if raw.get("closingPhrase"):
        game["closingPhrase"] = raw["closingPhrase"]
    return game


def build_app_game(raw: Json, library: Json) -> Json:
    """Retos propios de la app (`app/app_games.json`): sin zona y destacados en los Retos.

    Lo que cita una fuente (`source`) suma `sourceLabel`, que la app muestra junto a la
    explicación: el nombre del sector o de la página del periódico (ADR-0028), o el de una
    fuente oficial, que además suma `sourceUrl` (ADR-0038).
    """
    fields = ("id", "type", "title", "description", "instructions", "difficulty", "play")
    activities = []
    for raw_activity in raw["activities"]:
        activity = {k: copy.deepcopy(raw_activity[k]) for k in fields if raw_activity.get(k)}
        for item in sourced_items(activity.get("play") or {}):
            label = source_label(item.get("source"), library)
            if label:
                item["sourceLabel"] = label
            url = source_url(item.get("source"), library)
            if url:
                item["sourceUrl"] = url
        activities.append(activity)
    return {
        "id": raw["id"],
        "schemaVersion": SCHEMA_VERSION,
        "title": raw["title"],
        "featured": True,
        "activities": activities,
    }


def content_library(
    raw_sectors: list[Json],
    home: Json,
    raw_games: list[Json],
    names: dict[str, str] | None = None,
    external: list[Json] | None = None,
) -> Json:
    """Lo que el contenido de la app puede citar: secciones y portada del periódico,
    actividades y fuentes oficiales.

    `names` lleva el nombre corto de cada sector, para la etiqueta de la fuente (ADR-0019 y
    ADR-0028). `external` es el registro de fuentes oficiales (ADR-0038).
    """
    return {
        "sections": {
            (sector["id"], section["id"]): section.get("paragraphs", [])
            for sector in raw_sectors
            for section in sector.get("sections", [])
        },
        "pages": {"home": home.get("paragraphs", [])},
        "activities": {activity["id"]: activity for game in raw_games for activity in game["activities"]},
        "names": names or {},
        "external": {entry.get("id"): entry for entry in external or []},
    }


def load_external_sources(seeds: Path) -> list[Json]:
    """El registro de fuentes oficiales (`app/external_sources.json`, ADR-0038)."""
    path = seeds / "app" / "external_sources.json"
    return load_json(path)["sources"] if path.exists() else []


def sourced_items(play: Json) -> list[Json]:
    """Lo que cita una fuente en los datos de un reto: tarjetas, preguntas, opciones de la
    ribera y el propio reto (el efecto represa del puente)."""
    items: list[Json] = [*play.get("cards", []), *play.get("questions", [])]
    items += [choice for stretch in play.get("stretches", []) for choice in stretch.get("choices", [])]
    if "source" in play:
        items.append(play)
    return items


def _external_source(source: Any, library: Json) -> Json | None:
    if not isinstance(source, dict) or set(source) != {"externalId"}:
        return None
    return library["external"].get(source["externalId"])


def source_label(source: Any, library: Json) -> str | None:
    """Cómo se nombra la fuente en la app: "Puerta de la Ciudad (B2)", la portada o la
    etiqueta de una fuente oficial ("INEC · …")."""
    if external := _external_source(source, library):
        return external.get("label")
    if _cited_paragraphs(source, library) is None:
        return None
    if "page" in source:
        return "Portada del periódico"
    sector_id = source["sectorId"]
    name = library["names"].get(sector_id)
    return f"{name} ({sector_id})" if name else sector_id


def source_url(source: Any, library: Json) -> str | None:
    """La página de una fuente oficial; el periódico no tiene (está dentro de la app)."""
    external = _external_source(source, library)
    return external.get("url") if external else None


def _cited_paragraphs(source: Any, library: Json) -> list[str] | None:
    """Los párrafos que cita una sección de sector o una página, o None si no existen."""
    if not isinstance(source, dict):
        return None
    if "sectorId" in source:
        paragraphs = library["sections"].get((source["sectorId"], source.get("sectionId")))
    elif "page" in source:
        paragraphs = library["pages"].get(source["page"])
    else:
        return None
    if not paragraphs:
        return None
    chosen = source.get("paragraphs")
    if chosen is None:
        return paragraphs
    in_range = all(isinstance(i, int) and not isinstance(i, bool) and 0 <= i < len(paragraphs) for i in chosen)
    return [paragraphs[i] for i in chosen] if isinstance(chosen, list) and chosen and in_range else None


def build_step(raw: Json, library: Json) -> Json:
    kind = raw.get("type")
    if kind == "text":
        step: Json = {"type": "text", "text": raw.get("text"), "source": raw.get("source")}
        # El nivel 2 ("Saber más") es el texto del periódico: no se copia a mano (ADR-0019).
        paragraphs = _cited_paragraphs(raw.get("source"), library)
        if paragraphs:
            step["moreInfo"] = "\n\n".join(paragraphs)
        return step
    if kind == "image":
        return {"type": "image", "imageUrl": raw.get("imageUrl"), "altText": raw.get("altText")}
    return {"type": kind, "questionIds": raw.get("questionIds")}


def build_lesson(raw: Json, library: Json) -> Json:
    lesson: Json = {"id": raw["id"], "schemaVersion": SCHEMA_VERSION, "title": raw["title"]}
    for field in ("riverId", "sectorId"):
        if raw.get(field):
            lesson[field] = raw[field]
    lesson["difficulty"] = raw.get("difficulty")
    lesson["order"] = raw.get("order")
    lesson["steps"] = [build_step(step, library) for step in raw.get("steps", [])]
    lesson["questions"] = [
        {field: question[field] for field in QUESTION_FIELDS if field in question} for question in raw.get("questions", [])
    ]
    return lesson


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
    gamification["contentRewards"] = content_rewards(rivers, sectors)
    game_overlay = {k: v for k, v in load_json(app_seeds / "game_overlay.json").items() if not k.startswith("_")}
    app_games_path = app_seeds / "app_games.json"
    app_games = load_json(app_games_path)["games"] if app_games_path.exists() else []
    raw_games = load_json(seeds / "games.json")
    home_path = seeds / "home.json"
    library = content_library(
        raw_sectors,
        load_json(home_path) if home_path.exists() else {},
        raw_games,
        names={sector["id"]: sector["shortName"] for sector in sectors},
        external=load_external_sources(seeds),
    )
    raw_lessons = [load_json(path) for path in sorted((seeds / "lessons").glob("*.json"))]
    return {
        "games.json": [
            *(build_game(game, game_overlay) for game in raw_games),
            *(build_app_game(game, library) for game in app_games),
        ],
        "lessons.json": sorted(
            (build_lesson(raw, library) for raw in raw_lessons),
            key=lambda lesson: (lesson["order"] if isinstance(lesson["order"], int) else 0, lesson["id"]),
        ),
        "sectors.json": sectors,
        "rivers.json": {"attribution": geometry["attribution"], "rivers": rivers},
        "gamification.json": gamification,
        "flow_reaches.json": build_flow_reaches(load_json(app_seeds / "flood_watch.json")),
    }


def build_flow_reaches(flood_watch: Json) -> list[Json]:
    """Los tramos vigilados, en su orden (de aguas arriba a aguas abajo), para que la app pida su
    caudal en el modo local. En el modo servidor llega con todo en `riverFlows/` (ADR-0039)."""
    return [{field: reach[field] for field in FLOW_REACH_FIELDS} for reach in flood_watch["reaches"]]


def validate_flow_reaches(reaches: list[Json], rivers: list[Json], sectors: list[Json]) -> list[str]:
    """Cada tramo es de un río y unos sectores que la app conoce; `parse_config` valida el resto."""
    river_ids, sector_ids = {river["id"] for river in rivers}, {sector["id"] for sector in sectors}
    errors = []
    for reach in reaches:
        if reach["riverId"] not in river_ids:
            errors.append(f"app/flood_watch.json: el tramo {reach['id']} es de un río que no existe: {reach['riverId']}")
        for sector_id in reach["sectorIds"]:
            if sector_id not in sector_ids:
                errors.append(f"app/flood_watch.json: el tramo {reach['id']} cita el sector {sector_id}, que no existe")
    return errors


def eco_content_id(river_id: str) -> str:
    """`refId` del Eco-Datos de un río en `content_viewed` (ADR-0027)."""
    return f"eco-{river_id}"


def content_rewards(rivers: list[Json], sectors: list[Json]) -> dict[str, str]:
    """Contenido de alta prioridad que da Gotas XP la primera vez que se consulta
    (ADR-0027): `{refId: contentType}`. Lo marca el contenido con `priority: high`
    (y `ecoPriority: high` en un río para su Eco-Datos); el backend solo acepta un
    `content_viewed` de esta lista y la app solo lo emite para lo marcado."""
    rewards: dict[str, str] = {}
    for river in rivers:
        if river.get("priority") == HIGH_PRIORITY:
            rewards[river["id"]] = "river_story"
        if river.get("ecoPriority") == HIGH_PRIORITY:
            rewards[eco_content_id(river["id"])] = "eco_report"
    for sector in sectors:
        if sector.get("priority") == HIGH_PRIORITY:
            rewards[sector["id"]] = "river_story"
    return dict(sorted(rewards.items()))


def validate_priorities(rivers: list[Json], sectors: list[Json]) -> list[str]:
    errors = []
    for kind, items, fields in (("río", rivers, ("priority", "ecoPriority")), ("sector", sectors, ("priority",))):
        for item in items:
            for field in fields:
                if field in item and item[field] != HIGH_PRIORITY:
                    errors.append(f"{kind} {item['id']}: «{field}» solo puede ser «{HIGH_PRIORITY}»")
    ids = [river["id"] for river in rivers] + [sector["id"] for sector in sectors]
    ids += [eco_content_id(river["id"]) for river in rivers]
    if len(ids) != len(set(ids)):
        errors.append("Dos contenidos (ríos, sectores o Eco-Datos) comparten ID: content_viewed no los distinguiría")
    return errors


def validate_river_photos(rivers: list[Json], app_dir: Path | None = None) -> list[str]:
    """Cada foto trae crédito completo, una licencia libre y un archivo liviano dentro de la app."""
    app_dir = app_dir or APP_DIR
    errors: list[str] = []
    seen: set[str] = set()
    for river in rivers:
        for index, photo in enumerate(river.get("photos", []), start=1):
            where = f"río {river['id']}, foto {index}"
            missing = [field for field in PHOTO_REQUIRED_FIELDS if not photo.get(field)]
            if missing:
                errors.append(f"{where}: faltan {', '.join(missing)}")
            unknown = sorted(set(photo) - PHOTO_FIELDS)
            if unknown:
                errors.append(f"{where}: campos desconocidos {', '.join(unknown)}")
            license_name = photo.get("license", "")
            if license_name and not PHOTO_LICENSE.match(license_name):
                errors.append(f"{where}: la licencia «{license_name}» no permite cualquier uso (solo CC0, CC BY o CC BY-SA)")
            for field in ("licenseUrl", "sourceUrl"):
                if photo.get(field) and not photo[field].startswith("https://"):
                    errors.append(f"{where}: «{field}» tiene que ser una URL https")
            asset = photo.get("asset")
            if not asset:
                continue
            if asset in seen:
                errors.append(f"{where}: {asset} ya se usa en otra foto")
            seen.add(asset)
            if not (asset.startswith("assets/images/") and asset.endswith(".webp")):
                errors.append(f"{where}: {asset} tiene que ser un .webp de assets/images/")
                continue
            path = app_dir / asset
            if not path.is_file():
                errors.append(f"{where}: no existe {asset}")
            elif path.stat().st_size > PHOTO_MAX_BYTES:
                errors.append(f"{where}: {asset} supera los {PHOTO_MAX_BYTES // 1024} KB (gama básica, RNF-03)")
    return errors


def validate_games(games: list[Json], seeds: Path | None = None) -> list[str]:
    errors: list[str] = []
    seeds = seeds or SEEDS
    zones = {zone["id"] for zone in load_json(seeds / "zones.json")}
    overlay_doc = {k: v for k, v in load_json(seeds / "app" / "game_overlay.json").items() if not k.startswith("_")}
    # Las retiradas no se exportan: que existan en el periódico lo revisa validate().
    overlay = {k for k in overlay_doc if not is_retired(k, overlay_doc)}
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
            elif kind in GAME_TYPES and kind not in APP_PLAYABLE_TYPES:
                errors.append(
                    f"{activity_id}: la app ya no juega «{kind}»; márcala con «retired» en app/game_overlay.json (ADR-0028)"
                )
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
    """Que un reto se pueda jugar hasta el final con sus datos (ADR-0024 y ADR-0028)."""
    if not isinstance(play, dict):
        return ["faltan sus datos para jugar («play»)"]
    if kind in CLASSIFY_TYPES:
        return _classify_problems(play)
    if kind == "estimate":
        return _estimate_problems(play)
    if kind == "river_cleaner":
        return _cleaner_problems(play)
    if kind == "bridge_unclog":
        return _bridge_problems(play)
    if kind == "hazard_drain":
        return _drain_problems(play)
    if kind == "riverbank":
        return _riverbank_problems(play)
    return []


def _is_int(value: Any) -> bool:
    return isinstance(value, int) and not isinstance(value, bool)


def _is_number(value: Any) -> bool:
    return isinstance(value, (int, float)) and not isinstance(value, bool)


def _cleaner_problems(play: Json) -> list[str]:
    items = play.get("items") or []
    goal = play.get("goal")
    limit = play.get("timeLimitSeconds")
    penalty = play.get("penaltySeconds")
    if not _is_int(goal) or goal < 1:
        return ["«goal» debe ser un número entero positivo"]
    if not any(item.get("trash") for item in items) or all(item.get("trash") for item in items):
        return ["«items» necesita basura y también algo que sea parte del río"]
    if limit is not None and (not _is_int(limit) or limit < 15):
        return ["«timeLimitSeconds» debe ser un número entero de al menos 15"]
    if penalty is not None and (limit is None or not _is_int(penalty) or not 0 <= penalty < limit):
        return ["«penaltySeconds» necesita «timeLimitSeconds» y debe ser un entero menor que él"]
    return []


def _classify_problems(play: Json) -> list[str]:
    categories = play.get("categories")
    cards = play.get("cards")
    if not isinstance(categories, list) or len(categories) < 2:
        return ["«categories» necesita al menos 2 categorías"]
    ids = [category.get("id") for category in categories]
    if not all(ids) or not all(category.get("label") for category in categories) or len(set(ids)) != len(ids):
        return ["cada categoría necesita un «id» propio y un «label»"]
    if not isinstance(cards, list) or len(cards) < 3:
        return ["«cards» necesita al menos 3 tarjetas"]
    problems: list[str] = []
    for i, card in enumerate(cards, start=1):
        if not card.get("text") or not card.get("explanation"):
            problems.append(f"tarjeta {i}: necesita «text» y «explanation»")
        if card.get("answer") not in ids:
            problems.append(f"tarjeta {i}: «answer» tiene que ser una de las categorías {ids}")
    unused = [category_id for category_id in ids if all(card.get("answer") != category_id for card in cards)]
    if unused and not problems:
        problems.append(f"ninguna tarjeta es de la categoría {unused[0]}")
    if play.get("followUp") not in (None, *FOLLOW_UPS):
        problems.append(f"«followUp» desconocido «{play['followUp']}»")
    return problems


def _bridge_problems(play: Json) -> list[str]:
    """Destapa el puente (ADR-0038): meta sin tiempo, tapón y velocidad contra reloj."""
    items = play.get("items") or []
    limit = play.get("timeLimitSeconds")
    for key in ("goal", "capacity"):
        if not _is_int(play.get(key)) or play[key] < 1:
            return [f"«{key}» debe ser un número entero positivo"]
    travel = play.get("travelSeconds")
    if not _is_int(travel) or not 3 <= travel <= 20:
        return ["«travelSeconds» debe ser un número entero entre 3 y 20"]
    if not any(item.get("trash") for item in items) or all(item.get("trash") for item in items):
        return ["«items» necesita basura y también algo que sea parte del río"]
    if limit is not None and (not _is_int(limit) or limit < 15):
        return ["«timeLimitSeconds» debe ser un número entero de al menos 15"]
    return []


def _drain_problems(play: Json) -> list[str]:
    """Antes de que llegue al río (ADR-0038): un reto de clasificar con tiempo por objeto."""
    problems = _classify_problems(play)
    seconds = play.get("secondsPerCard")
    if seconds is not None and (not _is_int(seconds) or seconds < 5):
        problems.append("«secondsPerCard» debe ser un número entero de al menos 5")
    return problems


def _riverbank_problems(play: Json) -> list[str]:
    """Ribera viva (ADR-0038): cada tramo se puede restaurar y tiene algo que lo daña."""
    stretches = play.get("stretches")
    if not isinstance(stretches, list) or len(stretches) < 2:
        return ["«stretches» necesita al menos 2 tramos"]
    problems: list[str] = []
    for i, stretch in enumerate(stretches, start=1):
        choices = stretch.get("choices")
        if not stretch.get("place") or not stretch.get("problem"):
            problems.append(f"tramo {i}: necesita «place» y «problem»")
        if not (stretch.get("visitor") or {}).get("message"):
            problems.append(f"tramo {i}: necesita la fauna que vuelve («visitor» con «message»)")
        if not isinstance(choices, list) or len(choices) < 2:
            problems.append(f"tramo {i}: «choices» necesita al menos 2 opciones")
            continue
        if not all(choice.get("label") and choice.get("explanation") for choice in choices):
            problems.append(f"tramo {i}: cada opción necesita «label» y «explanation»")
        if not all(isinstance(choice.get("good"), bool) for choice in choices):
            problems.append(f"tramo {i}: «good» de cada opción tiene que ser true o false")
        elif all(choice["good"] for choice in choices) or not any(choice["good"] for choice in choices):
            problems.append(f"tramo {i}: necesita una opción que proteja la orilla y otra que la dañe")
        labels = [choice.get("label") for choice in choices]
        if len(set(labels)) != len(labels):
            problems.append(f"tramo {i}: dos opciones dicen lo mismo")
    return problems


def _estimate_problems(play: Json) -> list[str]:
    questions = play.get("questions")
    if not isinstance(questions, list) or len(questions) < 3:
        return ["«questions» necesita al menos 3 preguntas"]
    problems: list[str] = []
    for i, question in enumerate(questions, start=1):
        low, high, step, answer = (question.get(key) for key in ("min", "max", "step", "answer"))
        if not question.get("prompt") or not question.get("unit") or not question.get("explanation"):
            problems.append(f"pregunta {i}: necesita «prompt», «unit» y «explanation»")
        elif not all(_is_number(value) for value in (low, high, step, answer)):
            problems.append(f"pregunta {i}: «min», «max», «step» y «answer» deben ser números")
        elif not (low < high and step > 0 and low <= answer <= high):
            problems.append(f"pregunta {i}: hace falta min < max, step > 0 y la respuesta dentro del rango")
        elif (high - low) / step > 1000:
            problems.append(f"pregunta {i}: el deslizador tendría más de 1000 pasos")
    return problems


def validate_retired(overlay: Json, raw_games: list[Json]) -> list[str]:
    """Lo que el overlay retira tiene que existir en el periódico (ADR-0028)."""
    newspaper = {activity["id"] for game in raw_games for activity in game["activities"]}
    return [
        f"app/game_overlay.json: la actividad retirada {activity_id} no existe en el periódico"
        for activity_id in sorted(overlay)
        if is_retired(activity_id, overlay) and activity_id not in newspaper
    ]


def _cited_items(kind: str, play: Json) -> list[tuple[str, Json]]:
    """Lo que tiene que citar una fuente en cada tipo de reto, con cómo se nombra en un error."""
    if kind in CLASSIFY_TYPES or kind == "hazard_drain":
        return [(f"tarjeta {i}", card) for i, card in enumerate(play.get("cards") or [], start=1)]
    if kind == "estimate":
        return [(f"pregunta {i}", question) for i, question in enumerate(play.get("questions") or [], start=1)]
    if kind == "riverbank":
        return [
            (f"tramo {i}, opción {j}", choice)
            for i, stretch in enumerate(play.get("stretches") or [], start=1)
            for j, choice in enumerate(stretch.get("choices") or [], start=1)
        ]
    if kind == "bridge_unclog":
        return [("el reto", play)]
    return []


def validate_game_sources(games: list[Json], library: Json) -> list[str]:
    """Cada dato de un reto cita una sección o una página del periódico (ADR-0028) o una
    fuente oficial del registro (ADR-0038)."""
    errors: list[str] = []
    for game in games:
        for activity in game["activities"]:
            for where, item in _cited_items(activity["type"], activity.get("play") or {}):
                source = item.get("source")
                if _external_source(source, library) is None and _cited_paragraphs(source, library) is None:
                    errors.append(
                        f"{activity['id']}: {where}: su «source» no cita una sección ni una página del periódico "
                        "que exista, ni una fuente oficial del registro"
                    )
    return errors


def validate_external_sources(registry: list[Json], games: list[Json]) -> list[str]:
    """El registro de fuentes oficiales (ADR-0038): completo, de páginas oficiales y citado."""
    where = "app/external_sources.json"
    errors: list[str] = []
    seen: set[str] = set()
    for index, entry in enumerate(registry, start=1):
        name = entry.get("id") or f"fuente {index}"
        missing = [field for field in EXTERNAL_SOURCE_FIELDS if not str(entry.get(field) or "").strip()]
        if missing:
            errors.append(f"{where}: {name}: faltan {', '.join(missing)}")
        if entry.get("id") in seen:
            errors.append(f"{where}: {name}: ID repetido")
        if entry.get("id"):
            seen.add(entry["id"])
        url = urlparse(str(entry.get("url") or ""))
        host = url.hostname or ""
        if entry.get("url") and (url.scheme != "https" or not (host in OFFICIAL_HOSTS or host.endswith(OFFICIAL_HOST_SUFFIXES))):
            errors.append(f"{where}: {name}: la URL tiene que ser https y de una página oficial (gob.ec o FAOLEX)")
        if entry.get("checked") and not ISO_DATE.match(str(entry["checked"])):
            errors.append(f"{where}: {name}: «checked» va como AAAA-MM-DD")
    cited = {
        item["source"]["externalId"]
        for game in games
        for activity in game["activities"]
        for item in sourced_items(activity.get("play") or {})
        if isinstance(item.get("source"), dict) and "externalId" in item["source"]
    }
    errors += [f"{where}: {source_id}: ningún reto la cita" for source_id in sorted(seen - cited)]
    return errors


def validate_gamification(rules: dict[str, Any]) -> list[str]:
    """La escalera de niveles, el tope diario y las insignias de nivel (ADR-0036)."""
    where = "app/gamification.json"
    levels = rules.get("levels") or []
    if not levels:
        return [f"{where}: no hay niveles"]
    errors: list[str] = []
    numbers = [level.get("level") for level in levels]
    if numbers != list(range(1, len(levels) + 1)):
        errors.append(f"{where}: los niveles se numeran de 1 en 1 desde el 1, y vienen {numbers}")
    thresholds = [level.get("minPoints") for level in levels]
    if thresholds[0] != 0:
        errors.append(f"{where}: el nivel 1 empieza en 0 Gotas XP")
    if not all(isinstance(value, int) for value in thresholds) or any(
        later <= earlier for earlier, later in itertools.pairwise(thresholds)
    ):
        errors.append(f"{where}: cada nivel pide más Gotas XP que el anterior")
    for level in levels:
        if not str(level.get("name") or "").strip() or not str(level.get("description") or "").strip():
            errors.append(f"{where}: el nivel {level.get('level')} necesita nombre y descripción")
    for badge in rules.get("badges", []):
        wanted = (badge.get("rule") or {}).get("level")
        if wanted is not None and wanted not in numbers:
            errors.append(f"{where}: la insignia {badge.get('id')} pide el nivel {wanted}, que no existe")
    cap = rules.get("repeatCap")
    if cap is not None:
        daily = cap.get("daily")
        if not isinstance(daily, int) or isinstance(daily, bool) or daily <= 0:
            errors.append(f"{where}: el tope diario es un entero mayor que 0")
        event_types = cap.get("eventTypes") or []
        if not event_types:
            errors.append(f"{where}: el tope diario no dice a qué eventos se aplica")
        for event_type in event_types:
            if event_type not in REPEATABLE_EVENTS:
                errors.append(f"{where}: {event_type} no se repite, así que no lleva tope diario")
    return errors


def validate_lessons(
    lessons: list[Json],
    library: Json,
    *,
    river_ids: set[str],
    trivia_lessons: dict[str, str],
    river_lessons: dict[str, str],
    mission_lessons: dict[str, tuple[str, str]] | None = None,
) -> list[str]:
    """Que cada lección se pueda mostrar y que cite al periódico (ADR-0019).

    `trivia_lessons` y `river_lessons` dicen qué lección pide cada trivia (por su
    actividad) y cada río: tienen que existir, y la de una trivia, tener preguntas.
    `mission_lessons` hace lo mismo con cada misión, por su ID: el tipo de evento
    de su meta y la lección que pide.
    """
    errors: list[str] = []
    sector_ids = {sector_id for sector_id, _ in library["sections"]}
    by_id: dict[str, Json] = {}
    orders: set[Any] = set()
    question_lessons: dict[Any, str] = {}
    for lesson in lessons:
        lesson_id = lesson["id"]
        if lesson_id in by_id:
            errors.append(f"{lesson_id}: ID de lección repetido")
        by_id[lesson_id] = lesson
        for question in lesson["questions"]:
            # Su ID es el refId de question_answered: repetido en otra lección,
            # las dos preguntas comparten evento y la segunda no suma.
            first = question_lessons.setdefault(question.get("id"), lesson_id)
            if first != lesson_id:
                errors.append(f"{lesson_id}: la pregunta {question.get('id')} ya está en la lección {first}")
        if "/" in lesson_id or not lesson_id.strip():
            errors.append(f"{lesson_id!r}: el ID de una lección no puede estar vacío ni llevar «/»")
        if lesson["difficulty"] not in LESSON_DIFFICULTIES:
            errors.append(f"{lesson_id}: dificultad desconocida «{lesson['difficulty']}»")
        order = lesson["order"]
        if not isinstance(order, int) or isinstance(order, bool):
            errors.append(f"{lesson_id}: «order» debe ser un número entero")
        elif order in orders:
            errors.append(f"{lesson_id}: otra lección ya tiene el orden {order}")
        orders.add(order)
        if lesson.get("riverId") and lesson["riverId"] not in river_ids:
            errors.append(f"{lesson_id}: el río {lesson['riverId']} no existe")
        if lesson.get("sectorId") and lesson["sectorId"] not in sector_ids:
            errors.append(f"{lesson_id}: el sector {lesson['sectorId']} no existe")
        errors += [f"{lesson_id}: {problem}" for problem in _lesson_problems(lesson, library)]
    for activity_id, lesson_id in sorted(trivia_lessons.items()):
        if lesson_id not in by_id:
            errors.append(f"app/game_overlay.json: la trivia {activity_id} pide la lección {lesson_id}, que no existe")
        elif not by_id[lesson_id]["questions"]:
            errors.append(f"app/game_overlay.json: la trivia {activity_id} pide la lección {lesson_id}, que no tiene preguntas")
    for river_id, lesson_id in sorted(river_lessons.items()):
        if lesson_id not in by_id:
            errors.append(f"app/rivers.json: el río {river_id} pide la lección {lesson_id}, que no existe")
    for mission_id, (event_type, lesson_id) in sorted((mission_lessons or {}).items()):
        if lesson_id not in by_id:
            errors.append(f"app/gamification.json: la misión {mission_id} pide la lección {lesson_id}, que no existe")
        elif event_type == "quiz_completed" and not by_id[lesson_id]["questions"]:
            errors.append(
                f"app/gamification.json: la misión {mission_id} pide la trivia de {lesson_id}, que no tiene preguntas"
            )
    return errors


def _lesson_problems(lesson: Json, library: Json) -> list[str]:
    problems: list[str] = []
    questions = {question.get("id"): question for question in lesson["questions"]}
    if len(questions) != len(lesson["questions"]):
        problems.append("dos preguntas tienen el mismo «id»")
    if not lesson["steps"]:
        problems.append("necesita al menos un paso")
    used: set[str] = set()
    for i, step in enumerate(lesson["steps"], start=1):
        kind = step["type"]
        if kind == "text":
            problems += [f"paso {i}: {problem}" for problem in _level_one_problems(step["text"])]
            if "moreInfo" not in step:
                problems.append(f"paso {i}: su «source» no cita una sección ni una página del periódico que exista")
        elif kind == "image":
            if not step["imageUrl"] or not step["altText"]:
                problems.append(f"paso {i}: una imagen necesita «imageUrl» y «altText»")
        elif kind == "question_block":
            ids = step["questionIds"]
            if not isinstance(ids, list) or not ids:
                problems.append(f"paso {i}: «questionIds» debe ser una lista con al menos una pregunta")
                continue
            for question_id in ids:
                if question_id not in questions:
                    problems.append(f"paso {i}: la pregunta {question_id} no existe en la lección")
                used.add(question_id)
        else:
            problems.append(f"paso {i}: tipo desconocido «{kind}»")
    for question_id, question in questions.items():
        if question_id not in used:
            problems.append(f"la pregunta {question_id} no aparece en ningún paso")
        problems += [f"{question_id}: {problem}" for problem in _question_problems(question, library)]
    return problems


def _level_one_problems(text: Any) -> list[str]:
    """Nivel 1 de lectura: de 2 a 4 frases de hasta 16 palabras (plan §2.2)."""
    if not isinstance(text, str) or not text.strip():
        return ["falta «text»"]
    sentences = [sentence for sentence in SENTENCE_END.split(text.strip()) if sentence]
    problems = [] if 2 <= len(sentences) <= 4 else [f"el nivel 1 lleva de 2 a 4 frases, no {len(sentences)}"]
    problems += [f"frase de nivel 1 demasiado larga: {s}" for s in sentences if len(s.split()) > 16]
    return problems


def _question_problems(question: Json, library: Json) -> list[str]:
    problems: list[str] = []
    options = question.get("options")
    if question.get("type") not in QUESTION_TYPES:
        problems.append(f"tipo desconocido «{question.get('type')}»")
    if not question.get("text"):
        problems.append("falta «text»")
    if not isinstance(options, list) or not 2 <= len(options) <= 4 or not all(isinstance(o, str) and o for o in options):
        problems.append("«options» debe tener de 2 a 4 textos")
    elif question.get("type") == "true_false" and len(options) != 2:
        problems.append("un verdadero o falso lleva exactamente 2 opciones")
    else:
        correct = question.get("correctIndex")
        if not isinstance(correct, int) or isinstance(correct, bool) or not 0 <= correct < len(options):
            problems.append("«correctIndex» no señala ninguna opción")
    if not question.get("feedbackCorrect") or not question.get("feedbackWrong"):
        problems.append("necesita «feedbackCorrect» y «feedbackWrong»")
    if question.get("difficulty") not in LESSON_DIFFICULTIES:
        problems.append(f"dificultad desconocida «{question.get('difficulty')}»")
    if not _question_source_exists(question.get("source"), library):
        problems.append("su «source» no cita una sección, una página ni una actividad del periódico que exista")
    return problems


def _question_source_exists(source: Any, library: Json) -> bool:
    if isinstance(source, dict) and "activityId" in source:
        activity = library["activities"].get(source["activityId"])
        if activity is None:
            return False
        question_id = source.get("questionId")
        return question_id is None or any(q.get("id") == question_id for q in activity.get("questions", []))
    return _cited_paragraphs(source, library) is not None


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
    raw_games = load_json(seeds / "games.json")
    external = load_external_sources(seeds)
    library = content_library(raw_sectors, load_json(seeds / "home.json"), raw_games, external=external)
    rivers = content["rivers.json"]["rivers"]
    errors: list[str] = [
        *validate_gamification(content["gamification.json"]),
        *validate_games(content["games.json"], seeds),
        *validate_retired(load_json(seeds / "app" / "game_overlay.json"), raw_games),
        *validate_game_sources(content["games.json"], library),
        *validate_external_sources(external, content["games.json"]),
        *validate_minors(raw_sectors),
        *validate_priorities(rivers, content["sectors.json"]),
        *validate_river_photos(rivers),
        *validate_flow_reaches(content["flow_reaches.json"], rivers, content["sectors.json"]),
        *validate_lessons(
            content["lessons.json"],
            library,
            river_ids={river["id"] for river in rivers},
            trivia_lessons={
                activity["id"]: activity["lessonId"]
                for game in content["games.json"]
                for activity in game["activities"]
                if activity.get("lessonId")
            },
            river_lessons={river["id"]: river["lessonId"] for river in rivers if river.get("lessonId")},
            mission_lessons={
                mission["id"]: (mission["goal"]["eventType"], mission["goal"]["refId"])
                for mission in content["gamification.json"]["missions"]
                if mission["goal"]["eventType"] in LESSON_EVENTS and mission["goal"].get("refId")
            },
        ),
    ]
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
