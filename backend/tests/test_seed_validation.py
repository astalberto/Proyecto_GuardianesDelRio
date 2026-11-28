"""Pruebas de los validadores del contenido (scripts/seed_firestore.py y
scripts/export_app_content.py).

No usan Firestore ni credenciales: validan listas de documentos y archivos JSON
en carpetas temporales. Cada caso de error rompe una sola cosa y espera un solo
mensaje, para que un refactor que pierda una comprobación se note.
"""

from __future__ import annotations

import json
import os
import subprocess
import sys
from pathlib import Path
from typing import Any

import export_app_content as export
import pytest
import seed_firestore as seed

SEED_SCRIPT = Path(__file__).resolve().parents[1] / "scripts" / "seed_firestore.py"


def write_json(path: Path, value: Any) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(value, ensure_ascii=False), encoding="utf-8")


def assert_single_error(errors: list[str], fragment: str) -> None:
    assert len(errors) == 1, errors
    assert fragment in errors[0], errors


def run_seed(*args: str, encoding: str = "utf-8") -> subprocess.CompletedProcess[str]:
    """Corre el script como lo haría alguien en una terminal, sin credenciales."""
    env = {
        key: value
        for key, value in os.environ.items()
        if key not in ("GOOGLE_APPLICATION_CREDENTIALS", "FIRESTORE_EMULATOR_HOST")
    }
    env["PYTHONIOENCODING"] = encoding
    return subprocess.run(
        [sys.executable, str(SEED_SCRIPT), *args],
        capture_output=True,
        text=True,
        encoding=encoding,
        errors="replace",
        env=env,
        check=False,
    )


# --- seed_firestore.validate() ------------------------------------------------


def valid_docs() -> list[tuple[str, str, dict]]:
    return [
        ("zones", "sur", {"id": "sur", "sectorIds": ["A1"]}),
        (
            "sectors",
            "A1",
            {"id": "A1", "zoneId": "sur", "testimonies": [{"author": "Rosa", "age": 40, "quote": "Cuidamos el río."}]},
        ),
        ("games", "A5", {"id": "A5", "zoneId": "sur", "activities": []}),
        ("content", "home", {"title": "Inicio"}),
    ]


def test_real_seed_is_valid() -> None:
    assert seed.validate(seed.build_documents(seed.DEFAULT_SEED_DIR, include_review=False)) == []


def test_minimal_seed_is_valid() -> None:
    assert seed.validate(valid_docs()) == []


def _with_doc(doc: tuple[str, str, dict]) -> list[tuple[str, str, dict]]:
    return [*valid_docs(), doc]


def _with_sector(**fields: Any) -> list[tuple[str, str, dict]]:
    docs = valid_docs()
    collection, doc_id, data = docs[1]
    docs[1] = (collection, doc_id, {**data, **fields})
    return docs


@pytest.mark.parametrize(
    ("docs", "fragment"),
    [
        pytest.param(_with_doc(("sectors", "A1", {"id": "A1", "zoneId": "sur"})), "ID duplicado: sectors/A1", id="duplicate-id"),
        pytest.param(_with_doc(("content", "a/b", {})), "ID inválido: content/'a/b'", id="id-with-slash"),
        pytest.param(_with_doc(("content", "  ", {})), "ID inválido: content/'  '", id="blank-id"),
        pytest.param(
            _with_doc(("content", "big", {"text": "x" * (seed.MAX_DOC_BYTES + 1)})),
            "content/big pesa",
            id="document-too-big",
        ),
        pytest.param(
            _with_doc(("content", "grid", {"rows": [["a", "b"]]})),
            "content/grid: array dentro de array en rows[0]",
            id="nested-array",
        ),
        pytest.param(_with_sector(zoneId="oeste"), "sectors/A1: zoneId 'oeste' no existe", id="unknown-zone"),
        pytest.param(
            _with_doc(("zones", "norte", {"id": "norte", "sectorIds": ["Z9"]})),
            "zones/norte: sector 'Z9' no existe",
            id="zone-points-to-missing-sector",
        ),
        pytest.param(
            _with_sector(testimonies=[{"author": "Ana", "age": 17, "quote": "…"}]),
            "sectors/A1: un testimonio de menor lleva edad exacta",
            id="minor-with-exact-age",
        ),
    ],
)
def test_validate_reports_each_error_class(docs: list[tuple[str, str, dict]], fragment: str) -> None:
    assert_single_error(seed.validate(docs), fragment)


def test_validate_accepts_an_adult_of_exactly_18() -> None:
    assert seed.validate(_with_sector(testimonies=[{"author": "Ana", "age": 18, "quote": "…"}])) == []


def test_validate_accepts_a_minor_with_alias_and_age_range() -> None:
    docs = _with_sector(testimonies=[{"author": "Brisa", "ageRange": "teen", "quote": "…"}])
    assert seed.validate(docs) == []


# --- export_app_content: juegos y menores -------------------------------------


MAZE_PLAY = {"maze": ["S.#", "#.#", "#.G"]}


def maze(**fields: Any) -> dict[str, Any]:
    activity = {
        "id": "A5-maze",
        "type": "maze",
        "title": "Laberinto",
        "description": "Encuentra la salida.",
        "play": MAZE_PLAY,
    }
    return {**activity, **fields}


def rounds(*options: dict[str, Any], mode: str = "find") -> dict[str, Any]:
    return {"rounds": [{"prompt": "Toca las causas.", "mode": mode, "options": list(options)}]}


def joke(activity_id: str = "A5-chiste") -> dict[str, Any]:
    return {"id": activity_id, "type": "joke", "title": "Chiste"}


def game(*activities: dict[str, Any], game_id: str = "A5", zone_id: str = "sur") -> dict[str, Any]:
    return {"id": game_id, "zoneId": zone_id, "title": "Zona Sur", "activities": list(activities)}


@pytest.fixture
def content_seed(tmp_path: Path, monkeypatch: pytest.MonkeyPatch):
    """Apunta el exportador a un seed mínimo; devuelve con qué escribir su overlay."""
    seeds = tmp_path / "seeds"
    write_json(seeds / "zones.json", [{"id": "sur"}])
    monkeypatch.setattr(export, "SEEDS", seeds)

    def set_overlay(overlay: dict[str, Any]) -> None:
        write_json(seeds / "app" / "game_overlay.json", {"_nota": "fixture", **overlay})

    set_overlay({"A5-maze": {"title": "Laberinto", "description": "Encuentra la salida."}})
    return set_overlay


def test_real_content_is_valid() -> None:
    assert export.validate(export.build_all()) == []


def test_minimal_games_are_valid(content_seed) -> None:
    assert export.validate_games([game(maze(), joke())]) == []


def test_featured_app_game_goes_without_zone(content_seed) -> None:
    content_seed({})
    cleaner = {
        "id": "GDR-limpiador",
        "type": "river_cleaner",
        "title": "Limpiador",
        "description": "Saca la basura.",
        "play": {"goal": 3, "items": [{"name": "Botella", "trash": True}, {"name": "Pez", "trash": False}]},
    }
    assert export.validate_games([{"id": "GDR", "title": "Propios", "featured": True, "activities": [cleaner]}]) == []


def test_every_offered_game_has_a_playable_adaptation() -> None:
    games = export.build_all()["games.json"]
    offered = [a for g in games for a in g["activities"] if a["type"] in export.PLAY_TYPES]
    assert {a["id"] for a in offered} >= {"A5-detective", "A5-maze", "A5-spot", "C7-match", "C7-visual", "GDR-limpiador"}
    assert all("play" in a for a in offered)


@pytest.mark.parametrize(
    ("games", "overlay", "fragment"),
    [
        pytest.param([game(maze(type="karaoke"))], None, "A5-maze: tipo desconocido «karaoke»", id="unknown-type"),
        pytest.param([game(maze(), joke("chiste"))], None, "chiste: debe empezar por «A5-»", id="activity-without-prefix"),
        pytest.param(
            [game(maze(description=None))],
            None,
            "A5-maze: falta su texto en app/game_overlay.json",
            id="missing-overlay-text",
        ),
        pytest.param([game(joke("A-5-chiste"), game_id="A-5")], {}, "A-5: el ID de un juego no puede llevar «-»", id="dash-in-game-id"),
        pytest.param([game(maze(), zone_id="oeste")], None, "A5: la zona oeste no existe", id="unknown-zone"),
        pytest.param([game(maze(), joke(), joke())], None, "A5-chiste: ID de actividad repetido", id="repeated-activity"),
        pytest.param(
            [
                game(
                    {
                        "id": "A5-sopa",
                        "type": "word_search",
                        "title": "Sopa de letras",
                        "description": "Busca las palabras.",
                        "words": ["LOJA"],
                        "grid": ["LOJA", "LOJ"],
                    }
                )
            ],
            {},
            "A5-sopa: las filas de la grilla miden distinto",
            id="ragged-grid",
        ),
        pytest.param(
            [],
            {"A5-fantasma": {"title": "Fantasma", "description": "No existe."}},
            "app/game_overlay.json: la actividad A5-fantasma no existe",
            id="overlay-for-missing-activity",
        ),
        pytest.param([game(maze(play=None))], None, "A5-maze: falta su adaptación jugable", id="missing-play"),
        pytest.param(
            [game(maze(play={"maze": ["S#", "#G"]}))], None, "A5-maze: el laberinto no tiene salida", id="maze-without-exit"
        ),
        pytest.param(
            [game(maze(play={"maze": ["S.", ".."]}))], None, "A5-maze: «maze» necesita exactamente una S", id="maze-without-goal"
        ),
        pytest.param(
            [
                game(
                    maze(
                        type="spot_the_errors",
                        play=rounds({"text": "Sembrar", "correct": False}, {"text": "Caminar", "correct": False}),
                    )
                )
            ],
            None,
            "A5-maze: ronda 1: ninguna opción es correcta",
            id="round-without-answer",
        ),
        pytest.param(
            [game(maze(type="match_lines", play={"pairs": [{"left": "Río", "right": "Agua"}]}))],
            None,
            "A5-maze: «pairs» necesita al menos 2 parejas",
            id="match-with-one-pair",
        ),
        pytest.param([game(maze(difficulty="extrema"))], None, "A5-maze: dificultad desconocida", id="unknown-difficulty"),
        pytest.param(
            [{"id": "GDR", "title": "Propios", "activities": [joke("GDR-chiste")]}],
            {},
            "GDR: falta zoneId",
            id="zone-only-optional-when-featured",
        ),
    ],
)
def test_validate_games_reports_each_check(
    content_seed, games: list[dict[str, Any]], overlay: dict[str, Any] | None, fragment: str
) -> None:
    if overlay is not None:
        content_seed(overlay)
    assert_single_error(export.validate_games(games), fragment)


@pytest.mark.parametrize(
    ("testimony", "fragment"),
    [
        pytest.param({"author": "Ana", "age": 12}, "B2: un testimonio de menor lleva edad exacta", id="exact-age"),
        pytest.param({"ageRange": "child"}, "B2: un testimonio de menor necesita un alias en author", id="minor-without-alias"),
    ],
)
def test_validate_minors_rejects(testimony: dict[str, Any], fragment: str) -> None:
    assert_single_error(export.validate_minors([{"id": "B2", "testimonies": [testimony]}]), fragment)


@pytest.mark.parametrize(
    "testimony",
    [
        pytest.param({"author": "Rosa", "age": 35}, id="adult"),
        pytest.param({"author": "Brisa", "ageRange": "teen"}, id="minor-with-alias"),
    ],
)
def test_validate_minors_accepts(testimony: dict[str, Any]) -> None:
    assert export.validate_minors([{"id": "B2", "testimonies": [testimony]}]) == []


# --- El script del seed, de punta a punta --------------------------------------


# --- export_app_content: lecciones (ADR-0019) ---------------------------------


LIBRARY = export.content_library(
    [{"id": "A3", "sections": [{"id": "parque", "paragraphs": ["Primer párrafo.", "Segundo párrafo."]}]}],
    {"paragraphs": ["Portada."]},
    [{"id": "A5", "activities": [{"id": "A5-quiz", "type": "quiz", "questions": [{"id": "q4"}]}]}],
)
LEVEL_ONE = "El río pasa por el parque. Allí juegan las familias."
TEXT_STEP = {"type": "text", "text": LEVEL_ONE, "source": {"sectorId": "A3", "sectionId": "parque"}}
QUESTIONS_STEP = {"type": "question_block", "questionIds": ["q-1"]}


def question(**fields: Any) -> dict[str, Any]:
    base = {
        "id": "q-1",
        "type": "multiple_choice",
        "text": "¿Por qué visitan el parque?",
        "options": ["Por la pesca", "Por el juego"],
        "correctIndex": 1,
        "feedbackCorrect": "¡Muy bien!",
        "feedbackWrong": "¡Casi!",
        "difficulty": "easy",
        "source": {"activityId": "A5-quiz", "questionId": "q4"},
    }
    return {**base, **fields}


def raw_lesson(**fields: Any) -> dict[str, Any]:
    base = {
        "id": "leccion-a",
        "title": "El parque",
        "riverId": "malacatos",
        "sectorId": "A3",
        "difficulty": "easy",
        "order": 1,
        "steps": [TEXT_STEP, QUESTIONS_STEP],
        "questions": [question()],
    }
    return {**base, **fields}


def text_step(**fields: Any) -> dict[str, Any]:
    return {**TEXT_STEP, **fields}


def lesson_errors(
    *raw_lessons: dict[str, Any],
    trivia: dict[str, str] | None = None,
    rivers: dict[str, str] | None = None,
) -> list[str]:
    return export.validate_lessons(
        [export.build_lesson(raw, LIBRARY) for raw in raw_lessons],
        LIBRARY,
        river_ids={"malacatos"},
        trivia_lessons=trivia or {},
        river_lessons=rivers or {},
    )


def test_minimal_lesson_is_valid() -> None:
    assert lesson_errors(raw_lesson(), trivia={"A5-trivia": "leccion-a"}, rivers={"malacatos": "leccion-a"}) == []


@pytest.mark.parametrize(
    ("source", "more_info"),
    [
        pytest.param({"sectorId": "A3", "sectionId": "parque"}, "Primer párrafo.\n\nSegundo párrafo.", id="whole-section"),
        pytest.param({"sectorId": "A3", "sectionId": "parque", "paragraphs": [1]}, "Segundo párrafo.", id="one-paragraph"),
        pytest.param({"page": "home"}, "Portada.", id="front-page"),
    ],
)
def test_level_two_is_the_cited_newspaper_text(source: dict[str, Any], more_info: str) -> None:
    # Un «moreInfo» escrito a mano en el seed no llega a la app: el periódico no se copia.
    step = export.build_step(text_step(source=source, moreInfo="Escrito a mano."), LIBRARY)

    assert step["moreInfo"] == more_info


@pytest.mark.parametrize(
    ("lesson", "fragment"),
    [
        pytest.param(
            raw_lesson(steps=[text_step(source={"sectorId": "A3", "sectionId": "no-existe"}), QUESTIONS_STEP]),
            "leccion-a: paso 1: su «source» no cita una sección ni una página",
            id="unknown-section",
        ),
        pytest.param(
            raw_lesson(steps=[text_step(source={"sectorId": "A3", "sectionId": "parque", "paragraphs": [5]}), QUESTIONS_STEP]),
            "leccion-a: paso 1: su «source» no cita",
            id="paragraph-out-of-range",
        ),
        pytest.param(
            raw_lesson(steps=[text_step(text="Una sola frase."), QUESTIONS_STEP]),
            "leccion-a: paso 1: el nivel 1 lleva de 2 a 4 frases, no 1",
            id="one-sentence",
        ),
        pytest.param(
            raw_lesson(
                steps=[
                    text_step(text="El río largo y verde pasa cada día por el parque de la ciudad de Loja junto a las casas. Hola."),
                    QUESTIONS_STEP,
                ]
            ),
            "leccion-a: paso 1: frase de nivel 1 demasiado larga",
            id="long-sentence",
        ),
        pytest.param(
            raw_lesson(steps=[TEXT_STEP, {"type": "video"}, QUESTIONS_STEP]),
            "leccion-a: paso 2: tipo desconocido «video»",
            id="unknown-step-type",
        ),
        pytest.param(
            raw_lesson(steps=[TEXT_STEP, {"type": "question_block", "questionIds": ["q-1", "q-9"]}]),
            "leccion-a: paso 2: la pregunta q-9 no existe en la lección",
            id="block-asks-a-missing-question",
        ),
        pytest.param(
            raw_lesson(questions=[question(), question(id="q-2")]),
            "leccion-a: la pregunta q-2 no aparece en ningún paso",
            id="unused-question",
        ),
        pytest.param(
            raw_lesson(questions=[question(correctIndex=2)]),
            "leccion-a: q-1: «correctIndex» no señala ninguna opción",
            id="correct-index-out-of-range",
        ),
        pytest.param(
            raw_lesson(questions=[question(type="true_false", options=["Verdadero", "Falso", "No sé"])]),
            "leccion-a: q-1: un verdadero o falso lleva exactamente 2 opciones",
            id="true-false-with-three-options",
        ),
        pytest.param(
            raw_lesson(questions=[question(type="open")]),
            "leccion-a: q-1: tipo desconocido «open»",
            id="unknown-question-type",
        ),
        pytest.param(
            raw_lesson(questions=[question(feedbackWrong="")]),
            "leccion-a: q-1: necesita «feedbackCorrect» y «feedbackWrong»",
            id="missing-feedback",
        ),
        pytest.param(
            raw_lesson(questions=[question(source={"activityId": "Z9-quiz"})]),
            "leccion-a: q-1: su «source» no cita",
            id="unknown-activity",
        ),
        pytest.param(
            raw_lesson(questions=[question(source={"activityId": "A5-quiz", "questionId": "q9"})]),
            "leccion-a: q-1: su «source» no cita",
            id="unknown-question-of-the-newspaper-quiz",
        ),
        pytest.param(raw_lesson(difficulty="expert"), "leccion-a: dificultad desconocida «expert»", id="unknown-difficulty"),
        pytest.param(raw_lesson(order="1"), "leccion-a: «order» debe ser un número entero", id="order-not-an-integer"),
        pytest.param(raw_lesson(riverId="catamayo"), "leccion-a: el río catamayo no existe", id="unknown-river"),
        pytest.param(raw_lesson(sectorId="Z9"), "leccion-a: el sector Z9 no existe", id="unknown-sector"),
        pytest.param(raw_lesson(id="leccion/a"), "no puede estar vacío ni llevar «/»", id="id-with-slash"),
    ],
)
def test_validate_lessons_reports_each_check(lesson: dict[str, Any], fragment: str) -> None:
    assert_single_error(lesson_errors(lesson), fragment)


def test_two_lessons_cannot_share_their_id_or_order() -> None:
    assert_single_error(lesson_errors(raw_lesson(), raw_lesson(order=2)), "leccion-a: ID de lección repetido")
    assert_single_error(
        lesson_errors(raw_lesson(), raw_lesson(id="leccion-b")),
        "leccion-b: otra lección ya tiene el orden 1",
    )


def test_trivias_and_rivers_point_to_lessons_that_exist() -> None:
    assert_single_error(
        lesson_errors(raw_lesson(), trivia={"A5-trivia": "leccion-z"}),
        "la trivia A5-trivia pide la lección leccion-z, que no existe",
    )
    assert_single_error(
        lesson_errors(raw_lesson(steps=[TEXT_STEP], questions=[]), trivia={"A5-trivia": "leccion-a"}),
        "la trivia A5-trivia pide la lección leccion-a, que no tiene preguntas",
    )
    assert_single_error(
        lesson_errors(raw_lesson(), rivers={"zamora": "leccion-z"}),
        "el río zamora pide la lección leccion-z, que no existe",
    )


def test_dry_run_exits_zero_without_credentials() -> None:
    result = run_seed("--project", "demo-guardianes", "--dry-run")

    assert result.returncode == 0, result.stderr
    assert "Dry run: no se escribió nada." in result.stdout
    assert "Traceback" not in result.stderr


def test_broken_seed_prints_the_file_instead_of_a_traceback(tmp_path: Path) -> None:
    # cp1252 es la salida redirigida de una consola de Windows: el "❌" no cabe en
    # ella, y antes el script se caía justo al querer mostrar los errores.
    root = write_minimal_seed(tmp_path)
    (root / "sectors" / "A1.json").write_text('{"id": "A1",', encoding="utf-8")

    result = run_seed("--project", "demo-guardianes", "--seed-dir", str(root), "--dry-run", encoding="cp1252")

    assert result.returncode == 1
    assert "El seed tiene errores, no se subió nada" in result.stdout
    assert "sectors/A1.json: JSON mal formado" in result.stdout
    assert "Traceback" not in result.stderr


# --- Errores de forma: un mensaje con el archivo, nunca un traceback ----------


def write_minimal_seed(root: Path) -> Path:
    write_json(root / "zones.json", [{"id": "sur", "sectorIds": ["A1"]}])
    write_json(root / "sectors" / "A1.json", {"id": "A1", "zoneId": "sur"})
    write_json(root / "games.json", [{"id": "A5", "zoneId": "sur", "activities": []}])
    write_json(root / "home.json", {"title": "Inicio"})
    write_json(root / "about.json", {"title": "Créditos"})
    return root


def build_errors(seed_dir: Path) -> list[str]:
    with pytest.raises(seed.SeedError) as raised:
        seed.build_documents(seed_dir, include_review=False)
    return raised.value.errors


def test_minimal_seed_dir_builds(tmp_path: Path) -> None:
    docs = seed.build_documents(write_minimal_seed(tmp_path), include_review=False)

    assert [(collection, doc_id) for collection, doc_id, _ in docs] == [
        ("zones", "sur"),
        ("sectors", "A1"),
        ("games", "A5"),
        ("content", "home"),
        ("content", "about"),
    ]


@pytest.mark.parametrize(
    ("break_seed", "fragment"),
    [
        pytest.param(
            lambda root: (root / "sectors" / "A1.json").write_text('{"id": "A1",', encoding="utf-8"),
            "sectors/A1.json: JSON mal formado en la línea 1",
            id="malformed-json",
        ),
        pytest.param(
            lambda root: write_json(root / "sectors" / "A1.json", {"zoneId": "sur"}),
            "sectors/A1.json: falta el campo «id»",
            id="sector-without-id",
        ),
        pytest.param(
            lambda root: write_json(root / "zones.json", [{"sectorIds": []}]),
            "zones.json[0]: falta el campo «id»",
            id="zone-without-id",
        ),
        pytest.param(lambda root: (root / "home.json").unlink(), "home.json: no existe", id="missing-file"),
        pytest.param(
            lambda root: write_json(root / "games.json", {"id": "A5"}),
            "games.json: debe ser una lista de documentos",
            id="games-not-a-list",
        ),
        pytest.param(
            lambda root: write_json(root / "sectors" / "A1.json", ["A1"]),
            "sectors/A1.json: cada documento debe ser un objeto JSON",
            id="document-not-an-object",
        ),
        pytest.param(
            lambda root: (root / "about.json").write_bytes('{"title": "Créditos"}'.encode("latin-1")),
            "about.json: no está en UTF-8",
            id="not-utf8",
        ),
    ],
)
def test_build_documents_reports_shape_errors(tmp_path: Path, break_seed, fragment: str) -> None:
    root = write_minimal_seed(tmp_path)
    break_seed(root)

    assert_single_error(build_errors(root), fragment)


def test_build_documents_reports_every_broken_file_at_once(tmp_path: Path) -> None:
    root = write_minimal_seed(tmp_path)
    (root / "sectors" / "A1.json").write_text("{", encoding="utf-8")
    (root / "home.json").unlink()

    errors = build_errors(root)

    assert len(errors) == 2, errors
    assert any(error.startswith("sectors/A1.json: JSON mal formado") for error in errors)
    assert "home.json: no existe" in errors


@pytest.mark.parametrize("age", ["12", 12.0, True], ids=["text", "decimal", "boolean"])
def test_validate_rejects_an_age_that_is_not_an_integer(age: Any) -> None:
    docs = _with_sector(testimonies=[{"author": "Ana", "age": age, "quote": "…"}])

    assert_single_error(seed.validate(docs), "sectors/A1: la edad de un testimonio debe ser un número entero")


@pytest.mark.parametrize("age", ["12", 12.0], ids=["text", "decimal"])
def test_validate_minors_rejects_an_age_that_is_not_an_integer(age: Any) -> None:
    errors = export.validate_minors([{"id": "B2", "testimonies": [{"author": "Ana", "age": age}]}])

    assert_single_error(errors, "B2: la edad de un testimonio debe ser un número entero")


def test_export_names_a_malformed_json_file(tmp_path: Path) -> None:
    broken = tmp_path / "zones.json"
    broken.write_text("[{", encoding="utf-8")

    with pytest.raises(export.ContentError, match="zones.json: JSON mal formado"):
        export.load_json(broken)


# --- Lo que se sube: sectores y juegos con la forma de la app (ADR-0021) ------


def upload_documents() -> list[tuple[str, str, dict]]:
    raw = seed.build_documents(seed.DEFAULT_SEED_DIR)
    docs, errors = seed.app_documents(seed.DEFAULT_SEED_DIR, raw)
    assert errors == []
    return docs


def test_upload_is_valid_and_complete() -> None:
    docs = upload_documents()

    assert seed.validate(docs) == []
    counts: dict[str, int] = {}
    for collection, _, _ in docs:
        key = "lessons/*/questions" if collection.endswith("/questions") else collection
        counts[key] = counts.get(key, 0) + 1
    assert counts == {
        "zones": 3,
        "content": 2,
        "sectors": 13,
        "games": 4,
        "lessons": 3,
        "lessons/*/questions": 8,
        "config": 1,
    }


def test_lessons_are_uploaded_with_their_questions_apart() -> None:
    docs = {(collection, doc_id): data for collection, doc_id, data in upload_documents()}

    for lesson in export.build_all()["lessons.json"]:
        uploaded = docs[("lessons", lesson["id"])]
        assert "questions" not in uploaded
        assert uploaded == {k: v for k, v in lesson.items() if k != "questions"}
        assert uploaded["schemaVersion"] == export.SCHEMA_VERSION
        for question in lesson["questions"]:
            assert docs[(f"lessons/{lesson['id']}/questions", question["id"])] == question


def test_sectors_and_games_are_uploaded_with_the_app_shape() -> None:
    docs = {(collection, doc_id): data for collection, doc_id, data in upload_documents()}
    app_content = export.build_all()

    for sector in app_content["sectors.json"]:
        assert docs[("sectors", sector["id"])] == sector
        assert sector["schemaVersion"] == export.SCHEMA_VERSION
    for game in app_content["games.json"]:
        assert docs[("games", game["id"])] == game
        assert game["schemaVersion"] == export.SCHEMA_VERSION


def test_uploaded_sectors_carry_no_ages_or_review_notes() -> None:
    sectors = [data for collection, _, data in upload_documents() if collection == "sectors"]
    dumped = json.dumps(sectors, ensure_ascii=False)

    assert "dataQuality" not in dumped
    for sector in sectors:
        for testimony in sector["testimonies"]:
            assert "age" not in testimony
            assert "author" not in testimony


def test_gamification_rules_are_uploaded_for_the_backend() -> None:
    config = {doc_id: data for collection, doc_id, data in upload_documents() if collection == "config"}

    assert set(config) == {"gamification"}
    assert {"points", "levels", "badges", "missions"} <= set(config["gamification"])
    assert not any(key.startswith("_") for key in config["gamification"])


def test_dry_run_lists_the_config_document() -> None:
    result = run_seed("--project", "demo-guardianes", "--dry-run")

    assert result.returncode == 0, result.stderr
    assert "config/gamification" in result.stdout
