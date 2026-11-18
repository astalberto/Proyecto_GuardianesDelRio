"""Genera firebase/seeds/app/river_geometry.json con el trazado real de los ríos de Loja.

Fuente: OpenStreetMap (Overpass API), © colaboradores de OpenStreetMap, licencia ODbL.

Uso:
    python scripts/build_river_geometry.py                 # descarga de Overpass
    python scripts/build_river_geometry.py --input osm.json # usa una respuesta ya descargada

Une los tramos de cada río en líneas continuas y las simplifica para que pesen poco en
la app. Solo hay que volver a correrlo si se quiere actualizar el trazado.
"""

from __future__ import annotations

import argparse
import json
import math
import urllib.parse
import urllib.request
from pathlib import Path

OUTPUT = Path(__file__).resolve().parents[2] / "firebase" / "seeds" / "app" / "river_geometry.json"
OVERPASS_URL = "https://overpass-api.de/api/interpreter"
BBOX = "-4.10,-79.28,-3.88,-79.15"
QUERY = f"""[out:json][timeout:90];
way["waterway"]["name"~"Zamora|Malacatos|Jipiro",i]({BBOX});
out tags geom;"""

# Nombre en OpenStreetMap → río de la app. El Zamora Huayco es el brazo alto del Zamora.
RIVER_BY_OSM_NAME = {
    "rio malacatos": "malacatos",
    "río malacatos": "malacatos",
    "río zamora": "zamora",
    "río zamora huaycu": "zamora",
    "rio zamora huaycu": "zamora",
    "río jipiro": "jipiro",
}
SIMPLIFY_TOLERANCE_DEG = 0.00007  # unos 8 m a la latitud de Loja

Point = tuple[float, float]  # (lng, lat)


def download() -> dict:
    body = urllib.parse.urlencode({"data": QUERY}).encode()
    request = urllib.request.Request(OVERPASS_URL, data=body, headers={"User-Agent": "guardianes-map-data/1.0"})
    with urllib.request.urlopen(request, timeout=120) as response:
        return json.load(response)


def stitch(ways: list[list[Point]]) -> list[list[Point]]:
    """Une los tramos que comparten un extremo."""
    lines = [list(way) for way in ways if len(way) >= 2]
    merged = True
    while merged:
        merged = False
        for i, line in enumerate(lines):
            for j in range(i + 1, len(lines)):
                other = lines[j]
                if line[-1] == other[0]:
                    line.extend(other[1:])
                elif line[0] == other[-1]:
                    lines[i] = line = other[:-1] + line
                elif line[-1] == other[-1]:
                    line.extend(reversed(other[:-1]))
                elif line[0] == other[0]:
                    lines[i] = line = list(reversed(other[1:])) + line
                else:
                    continue
                del lines[j]
                merged = True
                break
            if merged:
                break
    return lines


def _distance_to_segment(p: Point, a: Point, b: Point) -> float:
    ax, ay, bx, by, px, py = *a, *b, *p
    dx, dy = bx - ax, by - ay
    if dx == 0 and dy == 0:
        return math.hypot(px - ax, py - ay)
    t = max(0.0, min(1.0, ((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy)))
    return math.hypot(px - (ax + t * dx), py - (ay + t * dy))


def simplify(line: list[Point], tolerance: float) -> list[Point]:
    """Douglas-Peucker iterativo."""
    keep = {0, len(line) - 1}
    stack = [(0, len(line) - 1)]
    while stack:
        start, end = stack.pop()
        worst, worst_index = 0.0, None
        for i in range(start + 1, end):
            distance = _distance_to_segment(line[i], line[start], line[end])
            if distance > worst:
                worst, worst_index = distance, i
        if worst_index is not None and worst > tolerance:
            keep.add(worst_index)
            stack += [(start, worst_index), (worst_index, end)]
    return [line[i] for i in sorted(keep)]


def build(osm: dict) -> dict:
    ways: dict[str, list[list[Point]]] = {}
    for element in osm["elements"]:
        if element["type"] != "way":
            continue
        river = RIVER_BY_OSM_NAME.get(element.get("tags", {}).get("name", "").strip().lower())
        if river:
            ways.setdefault(river, []).append([(p["lon"], p["lat"]) for p in element["geometry"]])

    rivers = {}
    for river, parts in sorted(ways.items()):
        rivers[river] = [
            [[round(lng, 5), round(lat, 5)] for lng, lat in simplify(line, SIMPLIFY_TOLERANCE_DEG)]
            for line in stitch(parts)
        ]
    return {
        "attribution": "© colaboradores de OpenStreetMap (ODbL)",
        "coordinateOrder": "lng,lat",
        "rivers": rivers,
    }


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--input", type=Path, help="Respuesta de Overpass ya descargada")
    args = parser.parse_args()
    osm = json.loads(args.input.read_text(encoding="utf-8")) if args.input else download()
    geometry = build(osm)
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    OUTPUT.write_text(json.dumps(geometry, ensure_ascii=False, separators=(",", ":")) + "\n", encoding="utf-8")
    for river, lines in geometry["rivers"].items():
        print(f"{river}: {len(lines)} línea(s), {sum(len(line) for line in lines)} puntos")
    print(f"Escrito {OUTPUT} ({OUTPUT.stat().st_size / 1024:.1f} KiB)")


if __name__ == "__main__":
    main()
