"""Genera el contenido que viaja dentro de la app (guardianes_del_rio/assets/content/).

Mientras no exista la sesión de usuario (F0.3) la app no puede leer Firestore, porque las
reglas exigen estar autenticado. Este script deriva sus datos de firebase/seeds/, de modo
que el periódico sigue teniendo un solo origen.

Uso:
    python scripts/export_app_content.py          # escribe los archivos
    python scripts/export_app_content.py --check  # falla si están desactualizados (para CI)

Además de copiar, protege a los lectores:
- nunca incluye `dataQuality` (notas internas);
- quita nombre y edad exacta de las personas menores de edad (CLAUDE.md, regla 7);
- deja solo el nombre de pila de las personas adultas;
- marca los testimonios sensibles, que la app muestra únicamente en "Saber más" (plan §2.2).
"""

from __future__ import annotations

import argparse
import json
import math
import re
import sys
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parents[2]
SEEDS = ROOT / "firebase" / "seeds"
APP_SEEDS = SEEDS / "app"
OUTPUT = ROOT / "guardianes_del_rio" / "assets" / "content"

LOJA_BBOX = {"lat": (-4.10, -3.88), "lng": (-79.28, -79.15)}
FULL_NAME_TO_FIRST_NAME = {"Katherine Ruiz": "Katherine", "Wilson Cabrera": "Wilson"}
SENSITIVE_TESTIMONY = re.compile(
    r"insegur|delincu|\brobos?\b|roban|asalt|droga|miedo|peligr|\bnoche\b|otro lado que haya más gente",
    re.IGNORECASE,
)
TOXIC_SPECIES = re.compile(r"cicuta|ricino|higuerilla", re.IGNORECASE)
SECTION_FIELDS = ("id", "title", "kicker", "subtitle", "paragraphs", "items")
Json = dict[str, Any]


def load_json(path: Path) -> Any:
    return json.loads(path.read_text(encoding="utf-8"))


def _clean_testimony(raw: Json) -> Json:
    author, age = raw.get("author"), raw.get("age")
    testimony: Json = {"quote": raw["quote"]}
    if isinstance(age, int) and age < 18:
        testimony["speaker"] = "Una persona joven del barrio"
    elif author:
        testimony["speaker"] = FULL_NAME_TO_FIRST_NAME.get(author, author)
    if raw.get("role") and not (isinstance(age, int) and age < 18):
        testimony["role"] = raw["role"]
    if SENSITIVE_TESTIMONY.search(raw["quote"]):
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
        for a, b in zip(line, line[1:]):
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


def build_all() -> dict[str, Any]:
    geometry = load_json(APP_SEEDS / "river_geometry.json")
    overlays = load_json(APP_SEEDS / "sector_overlay.json")
    raw_sectors = [load_json(path) for path in sorted((SEEDS / "sectors").glob("*.json"))]
    sectors = sorted(
        (build_sector(raw, overlays[raw["id"]], geometry) for raw in raw_sectors),
        key=lambda sector: sector["id"],
    )
    rivers = [
        {**river, "course": geometry["rivers"][river["id"]]}
        for river in load_json(APP_SEEDS / "rivers.json")
    ]
    gamification = {k: v for k, v in load_json(APP_SEEDS / "gamification.json").items() if not k.startswith("_")}
    return {
        "sectors.json": sectors,
        "rivers.json": {"attribution": geometry["attribution"], "rivers": rivers},
        "gamification.json": gamification,
    }


def validate(content: dict[str, Any]) -> list[str]:
    errors: list[str] = []
    text = json.dumps(content, ensure_ascii=False)
    for forbidden in ("dataQuality", "Brithany", "José Miguel"):
        if forbidden in text:
            errors.append(f"El contenido de la app no puede incluir «{forbidden}»")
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

    content = build_all()
    errors = validate(content)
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
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(serialize(value), encoding="utf-8", newline="\n")
        print(f"{name}: {path.stat().st_size / 1024:.1f} KiB")
    if stale:
        print("Desactualizados (corre export_app_content.py):", ", ".join(stale))
        sys.exit(1)


if __name__ == "__main__":
    main()
