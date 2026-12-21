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


SECTION = {"sectorId": "A3", "sectionId": "parque"}


def card(text: str, answer: str, **fields: Any) -> dict[str, Any]:
    return {"text": text, "answer": answer, "explanation": "Lo dice el periódico.", "source": SECTION, **fields}


MYTHS_PLAY = {
    "categories": [{"id": "myth", "label": "Mito"}, {"id": "fact", "label": "Dato"}],
    "cards": [
        card("La basura desaparece en el río.", "myth"),
        card("La basura atorada desborda el río.", "fact"),
        card("Las plantas protegen la orilla.", "fact"),
    ],
}


def estimate_question(**fields: Any) -> dict[str, Any]:
    question = {
        "prompt": "¿Cuánta lluvia cayó en 24 horas?",
        "unit": "l/m²",
        "min": 0,
        "max": 150,
        "step": 1,
        "answer": 76.6,
        "explanation": "Cayeron 76,6 l/m².",
        "source": SECTION,
    }
    return {**question, **fields}


ESTIMATE_PLAY = {"questions": [estimate_question(), estimate_question(), estimate_question()]}
CLEANER_PLAY = {
    "goal": 3,
    "timeLimitSeconds": 60,
    "penaltySeconds": 3,
    "items": [{"name": "Botella", "trash": True}, {"name": "Pez", "trash": False}],
}
BRIDGE_PLAY = {
    "items": [
        *({"name": name, "trash": True} for name in ("Funda", "Llanta", "Lata", "Botella")),
        *({"name": name, "trash": False} for name in ("Hoja", "Pez")),
    ],
    "source": SECTION,
}
DRAIN_PLAY = {
    "secondsPerCard": 12,
    "categories": [{"id": "organic", "label": "Orgánico"}, {"id": "apart", "label": "Aparte"}],
    "cards": [
        card("Cáscaras", "organic"),
        card("Pilas", "apart", source={"externalId": "mae-pilas"}),
        card("Medicinas", "apart"),
    ],
}


def choice(label: str, good: bool, **fields: Any) -> dict[str, Any]:
    return {"label": label, "good": good, "explanation": "Lo dice el periódico.", "source": SECTION, **fields}


def stretch(**fields: Any) -> dict[str, Any]:
    return {
        "place": "Capulí I",
        "problem": "La orilla se desmorona.",
        "visitor": {"message": "Volvió el mirlo"},
        "choices": [choice("Sembrar sauces", True), choice("Rellenar con escombros", False)],
        **fields,
    }


RIVERBANK_PLAY = {"stretches": [stretch(), stretch(place="Jipiro")]}
PLAYS = {
    "myth_or_fact": MYTHS_PLAY,
    "report_check": MYTHS_PLAY,
    "estimate": ESTIMATE_PLAY,
    "river_cleaner": CLEANER_PLAY,
    "bridge_unclog": BRIDGE_PLAY,
    "hazard_drain": DRAIN_PLAY,
    "riverbank": RIVERBANK_PLAY,
}


def challenge(activity_id: str = "GDR-mitos", kind: str = "myth_or_fact", **fields: Any) -> dict[str, Any]:
    """Un reto propio de la app, con sus datos para jugar."""
    activity = {"id": activity_id, "type": kind, "title": "Reto", "description": "Un reto.", "play": PLAYS[kind]}
    return {**activity, **fields}


def with_play(kind: str = "myth_or_fact", **changes: Any) -> dict[str, Any]:
    return {**PLAYS[kind], **changes}


def app_game(*activities: dict[str, Any]) -> dict[str, Any]:
    return {"id": "GDR", "title": "Retos", "featured": True, "activities": list(activities)}


def quiz(activity_id: str = "A5-quiz", **fields: Any) -> dict[str, Any]:
    activity = {"id": activity_id, "type": "quiz", "title": "Trivia", "description": "Responde.", "lessonId": "leccion-a"}
    return {**activity, **fields}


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

    set_overlay({"A5-quiz": {"title": "Trivia", "description": "Responde."}})
    return set_overlay


def test_real_content_is_valid() -> None:
    assert export.validate(export.build_all()) == []


def test_minimal_games_are_valid(content_seed) -> None:
    games = [
        game(quiz(), joke()),
        app_game(
            challenge(),
            challenge("GDR-reportar", "report_check"),
            challenge("GDR-estimar", "estimate"),
            challenge("GDR-limpiador", "river_cleaner"),
            challenge("GDR-puente", "bridge_unclog"),
            challenge("GDR-desague", "hazard_drain"),
            challenge("GDR-ribera", "riverbank"),
        ),
    ]
    assert export.validate_games(games) == []


def test_a_retired_activity_needs_no_overlay_text(content_seed) -> None:
    content_seed({"A5-quiz": {"title": "Trivia", "description": "Responde."}, "A5-maze": {"retired": True}})
    assert export.validate_games([game(quiz())]) == []


def test_retired_activities_are_not_exported() -> None:
    games = {game["id"]: game for game in export.build_all()["games.json"]}
    exported = {activity["id"] for game in games.values() for activity in game["activities"]}

    assert exported.isdisjoint({"A5-detective", "A5-maze", "A5-spot", "C7-match", "C7-visual"})
    assert {"A5-wordsearch", "A5-quiz", "C7-true-false", "C7-crossword", "C7-wordsearch"} <= exported


def test_every_offered_game_can_be_played() -> None:
    games = export.build_all()["games.json"]
    offered = [activity for game in games for activity in game["activities"] if activity["type"] in export.GAME_TYPES]

    assert all(activity["type"] in export.APP_PLAYABLE_TYPES for activity in offered)
    assert all("play" in activity for activity in offered if activity["type"] in export.PLAY_TYPES)
    gdr = next(game for game in games if game["id"] == "GDR")
    assert [activity["id"] for activity in gdr["activities"]] == [
        "GDR-reportar",
        "GDR-estimar",
        "GDR-mitos",
        "GDR-limpiador",
        "GDR-puente",
        "GDR-desague",
        "GDR-ribera",
    ]


def test_app_challenges_name_their_source() -> None:
    gdr = next(game for game in export.build_all()["games.json"] if game["id"] == "GDR")
    items = [item for activity in gdr["activities"] for item in export.sourced_items(activity["play"])]
    official = [item for item in items if "externalId" in item["source"]]

    # 21 tarjetas y preguntas de ADR-0028; 8 tarjetas, 11 opciones y el puente de ADR-0038.
    assert len(items) == 41
    assert all(item["sourceLabel"] for item in items)
    assert "Puerta de la Ciudad (B2)" in {item["sourceLabel"] for item in items}
    assert len(official) == 3
    assert all(item["sourceUrl"].startswith("https://") for item in official)
    assert all("sourceUrl" not in item for item in items if item not in official)


@pytest.mark.parametrize(
    ("games", "overlay", "fragment"),
    [
        pytest.param([game(quiz(type="karaoke"))], None, "A5-quiz: tipo desconocido «karaoke»", id="unknown-type"),
        pytest.param([game(quiz(), joke("chiste"))], None, "chiste: debe empezar por «A5-»", id="activity-without-prefix"),
        pytest.param(
            [game(quiz(description=None))],
            None,
            "A5-quiz: falta su texto en app/game_overlay.json",
            id="missing-overlay-text",
        ),
        pytest.param([game(joke("A-5-chiste"), game_id="A-5")], {}, "A-5: el ID de un juego no puede llevar «-»", id="dash-in-game-id"),
        pytest.param([game(quiz(), zone_id="oeste")], None, "A5: la zona oeste no existe", id="unknown-zone"),
        pytest.param([game(quiz(), joke(), joke())], None, "A5-chiste: ID de actividad repetido", id="repeated-activity"),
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
        pytest.param(
            [game({"id": "A5-maze", "type": "maze", "title": "Laberinto", "description": "Sigue el agua."})],
            {"A5-maze": {"title": "Laberinto", "description": "Sigue el agua."}},
            "A5-maze: la app ya no juega «maze»; márcala con «retired»",
            id="old-type-not-retired",
        ),
        pytest.param([app_game(challenge(play=None))], {}, "GDR-mitos: faltan sus datos para jugar", id="missing-play"),
        pytest.param(
            [app_game(challenge(play=with_play(categories=[{"id": "myth", "label": "Mito"}])))],
            {},
            "GDR-mitos: «categories» necesita al menos 2 categorías",
            id="one-category",
        ),
        pytest.param(
            [app_game(challenge(play=with_play(categories=[{"id": "myth", "label": "Mito"}, {"id": "myth", "label": "Dato"}])))],
            {},
            "GDR-mitos: cada categoría necesita un «id» propio",
            id="repeated-category",
        ),
        pytest.param(
            [app_game(challenge(play=with_play(cards=[*MYTHS_PLAY["cards"], card("¿Quizás?", "quizas")])))],
            {},
            "GDR-mitos: tarjeta 4: «answer» tiene que ser una de las categorías",
            id="answer-outside-the-categories",
        ),
        pytest.param(
            [app_game(challenge(play=with_play(cards=[card("Uno.", "myth"), card("Dos.", "myth"), card("Tres.", "myth")])))],
            {},
            "GDR-mitos: ninguna tarjeta es de la categoría fact",
            id="unused-category",
        ),
        pytest.param(
            [app_game(challenge(play=with_play(cards=[*MYTHS_PLAY["cards"][:2], card("Sin explicación.", "fact", explanation="")])))],
            {},
            "GDR-mitos: tarjeta 3: necesita «text» y «explanation»",
            id="card-without-explanation",
        ),
        pytest.param(
            [app_game(challenge(play=with_play(cards=MYTHS_PLAY["cards"][:2])))],
            {},
            "GDR-mitos: «cards» necesita al menos 3 tarjetas",
            id="two-cards",
        ),
        pytest.param(
            [app_game(challenge(play=with_play(followUp="compartir")))],
            {},
            "GDR-mitos: «followUp» desconocido «compartir»",
            id="unknown-follow-up",
        ),
        pytest.param(
            [app_game(challenge("GDR-estimar", "estimate", play=with_play("estimate", questions=ESTIMATE_PLAY["questions"][:2])))],
            {},
            "GDR-estimar: «questions» necesita al menos 3 preguntas",
            id="two-questions",
        ),
        pytest.param(
            [
                app_game(
                    challenge(
                        "GDR-estimar",
                        "estimate",
                        play=with_play("estimate", questions=[estimate_question(answer=200), *ESTIMATE_PLAY["questions"][1:]]),
                    )
                )
            ],
            {},
            "GDR-estimar: pregunta 1: hace falta min < max, step > 0 y la respuesta dentro del rango",
            id="answer-out-of-range",
        ),
        pytest.param(
            [
                app_game(
                    challenge(
                        "GDR-estimar",
                        "estimate",
                        play=with_play("estimate", questions=[estimate_question(min="0"), *ESTIMATE_PLAY["questions"][1:]]),
                    )
                )
            ],
            {},
            "GDR-estimar: pregunta 1: «min», «max», «step» y «answer» deben ser números",
            id="number-as-text",
        ),
        pytest.param(
            [
                app_game(
                    challenge(
                        "GDR-estimar",
                        "estimate",
                        play=with_play("estimate", questions=[estimate_question(step=0.01), *ESTIMATE_PLAY["questions"][1:]]),
                    )
                )
            ],
            {},
            "GDR-estimar: pregunta 1: el deslizador tendría más de 1000 pasos",
            id="too-many-steps",
        ),
        pytest.param(
            [app_game(challenge("GDR-limpiador", "river_cleaner", play=with_play("river_cleaner", timeLimitSeconds=5)))],
            {},
            "GDR-limpiador: «timeLimitSeconds» debe ser un número entero de al menos 15",
            id="too-short-a-race",
        ),
        pytest.param(
            [
                app_game(
                    challenge(
                        "GDR-limpiador",
                        "river_cleaner",
                        play={key: value for key, value in CLEANER_PLAY.items() if key != "timeLimitSeconds"},
                    )
                )
            ],
            {},
            "GDR-limpiador: «penaltySeconds» necesita «timeLimitSeconds»",
            id="penalty-without-race",
        ),
        pytest.param(
            [
                app_game(
                    challenge(
                        "GDR-puente",
                        "bridge_unclog",
                        play=with_play("bridge_unclog", items=BRIDGE_PLAY["items"][:5]),
                    )
                )
            ],
            {},
            "GDR-puente: «items» necesita al menos 6 cosas, dos por arco",
            id="bridge-too-small",
        ),
        pytest.param(
            [
                app_game(
                    challenge(
                        "GDR-puente",
                        "bridge_unclog",
                        play=with_play("bridge_unclog", items=[{"name": "Funda", "trash": True}] * 6),
                    )
                )
            ],
            {},
            "GDR-puente: «items» necesita basura y también algo que sea parte del río",
            id="bridge-only-trash",
        ),
        pytest.param(
            [
                app_game(
                    challenge(
                        "GDR-puente",
                        "bridge_unclog",
                        play=with_play("bridge_unclog", items=[{"name": "Funda"}] * 6),
                    )
                )
            ],
            {},
            "GDR-puente: cada cosa de «items» necesita «name» y «trash» (true o false)",
            id="bridge-item-without-trash",
        ),
        pytest.param(
            [app_game(challenge("GDR-desague", "hazard_drain", play=with_play("hazard_drain", secondsPerCard=2)))],
            {},
            "GDR-desague: «secondsPerCard» debe ser un número entero de al menos 5",
            id="drain-too-little-time",
        ),
        pytest.param(
            [app_game(challenge("GDR-desague", "hazard_drain", play=with_play("hazard_drain", cards=DRAIN_PLAY["cards"][:2])))],
            {},
            "GDR-desague: «cards» necesita al menos 3 tarjetas",
            id="drain-two-cards",
        ),
        pytest.param(
            [app_game(challenge("GDR-ribera", "riverbank", play=with_play("riverbank", stretches=[stretch()])))],
            {},
            "GDR-ribera: «stretches» necesita al menos 2 tramos",
            id="riverbank-one-stretch",
        ),
        pytest.param(
            [
                app_game(
                    challenge(
                        "GDR-ribera",
                        "riverbank",
                        play=with_play(
                            "riverbank",
                            stretches=[stretch(choices=[choice("Sauces", True), choice("Alisos", True)]), stretch()],
                        ),
                    )
                )
            ],
            {},
            "GDR-ribera: tramo 1: necesita una opción que proteja la orilla y otra que la dañe",
            id="riverbank-nothing-harms",
        ),
        pytest.param(
            [
                app_game(
                    challenge(
                        "GDR-ribera",
                        "riverbank",
                        play=with_play("riverbank", stretches=[stretch(), stretch(choices=[choice("Sauces", "sí"), choice("Talar", False)])]),
                    )
                )
            ],
            {},
            "GDR-ribera: tramo 2: «good» de cada opción tiene que ser true o false",
            id="riverbank-good-as-text",
        ),
        pytest.param(
            [app_game(challenge("GDR-ribera", "riverbank", play=with_play("riverbank", stretches=[stretch(visitor={}), stretch()])))],
            {},
            "GDR-ribera: tramo 1: necesita la fauna que vuelve",
            id="riverbank-without-visitor",
        ),
        pytest.param(
            [
                app_game(
                    challenge(
                        "GDR-ribera",
                        "riverbank",
                        play=with_play(
                            "riverbank",
                            stretches=[stretch(choices=[choice("Sauces", True), choice("Sauces", False)]), stretch()],
                        ),
                    )
                )
            ],
            {},
            "GDR-ribera: tramo 1: dos opciones dicen lo mismo",
            id="riverbank-repeated-choice",
        ),
        pytest.param(
            [
                app_game(
                    challenge(
                        "GDR-ribera",
                        "riverbank",
                        play=with_play("riverbank", stretches=[stretch(choices=[choice("Sauces", True)]), stretch()]),
                    )
                )
            ],
            {},
            "GDR-ribera: tramo 1: «choices» necesita al menos 2 opciones",
            id="riverbank-one-choice",
        ),
        pytest.param([game(quiz(difficulty="extrema"))], None, "A5-quiz: dificultad desconocida", id="unknown-difficulty"),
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


def official_source(**fields: Any) -> dict[str, Any]:
    source = {
        "id": "mae-pilas",
        "publisher": "Ministerio del Ambiente del Ecuador",
        "title": "Acuerdo Ministerial 022",
        "label": "Ministerio del Ambiente · Acuerdo 022",
        "url": "https://faolex.fao.org/docs/pdf/ecu139960.pdf",
        "checked": "2026-12-05",
        "supports": "Art. 16: devolver las pilas usadas.",
    }
    return {**source, **fields}


GAMES_LIBRARY = export.content_library(
    [{"id": "A3", "sections": [{"id": "parque", "paragraphs": ["El parque une tres barrios."]}]}],
    {"paragraphs": ["Portada."]},
    [],
    names={"A3": "La Tebaida"},
    external=[official_source()],
)
NOT_CITED = "su «source» no cita una sección ni una página del periódico que exista, ni una fuente oficial del registro"


def test_challenge_sources_must_exist_in_the_newspaper_or_the_registry() -> None:
    lost = card("Sin fuente.", "fact", source={"sectorId": "A3", "sectionId": "no-existe"})
    unknown = card("Fuente que no está.", "apart", source={"externalId": "no-registrada"})
    games = [
        app_game(
            challenge(play=with_play(cards=[lost, *MYTHS_PLAY["cards"]])),
            challenge("GDR-estimar", "estimate", play=with_play("estimate", questions=[*ESTIMATE_PLAY["questions"], estimate_question(source={"page": "contraportada"})])),
            challenge("GDR-desague", "hazard_drain", play=with_play("hazard_drain", cards=[*DRAIN_PLAY["cards"], unknown])),
            challenge(
                "GDR-ribera",
                "riverbank",
                play=with_play("riverbank", stretches=[stretch(), stretch(choices=[choice("Sauces", True), choice("Talar", False, source=None)])]),
            ),
            challenge("GDR-puente", "bridge_unclog", play={k: v for k, v in BRIDGE_PLAY.items() if k != "source"}),
        )
    ]

    assert export.validate_game_sources(games, GAMES_LIBRARY) == [
        f"GDR-mitos: tarjeta 1: {NOT_CITED}",
        f"GDR-estimar: pregunta 4: {NOT_CITED}",
        f"GDR-desague: tarjeta 4: {NOT_CITED}",
        f"GDR-ribera: tramo 2, opción 2: {NOT_CITED}",
        f"GDR-puente: el reto: {NOT_CITED}",
    ]


@pytest.mark.parametrize(
    ("source", "label"),
    [
        pytest.param(SECTION, "La Tebaida (A3)", id="sector-with-name"),
        pytest.param({"page": "home"}, "Portada del periódico", id="front-page"),
        pytest.param({"sectorId": "A3", "sectionId": "no-existe"}, None, id="missing-section"),
        pytest.param({"externalId": "mae-pilas"}, "Ministerio del Ambiente · Acuerdo 022", id="official-source"),
        pytest.param({"externalId": "no-registrada"}, None, id="unknown-official-source"),
        pytest.param({"externalId": "mae-pilas", "sectorId": "A3"}, None, id="mixed-source"),
    ],
)
def test_source_label_names_the_sector_the_page_or_the_official_source(source: dict[str, Any], label: str | None) -> None:
    assert export.source_label(source, GAMES_LIBRARY) == label


def test_only_official_sources_have_a_url() -> None:
    assert export.source_url({"externalId": "mae-pilas"}, GAMES_LIBRARY) == "https://faolex.fao.org/docs/pdf/ecu139960.pdf"
    assert export.source_url(SECTION, GAMES_LIBRARY) is None


def test_build_app_game_labels_choices_and_the_bridge() -> None:
    raw = app_game(challenge("GDR-ribera", "riverbank"), challenge("GDR-puente", "bridge_unclog"), challenge("GDR-desague", "hazard_drain"))
    built = export.build_app_game(raw, GAMES_LIBRARY)
    riverbank, bridge, drain = built["activities"]

    assert riverbank["play"]["stretches"][0]["choices"][0]["sourceLabel"] == "La Tebaida (A3)"
    assert bridge["play"]["sourceLabel"] == "La Tebaida (A3)"
    assert drain["play"]["cards"][1]["sourceLabel"] == "Ministerio del Ambiente · Acuerdo 022"
    assert drain["play"]["cards"][1]["sourceUrl"] == "https://faolex.fao.org/docs/pdf/ecu139960.pdf"
    # El registro no se toca al exportar: la tarjeta original no cambia.
    assert "sourceLabel" not in DRAIN_PLAY["cards"][1]


DRAIN_GAMES = [app_game(challenge("GDR-desague", "hazard_drain"))]


def test_a_cited_official_source_is_valid() -> None:
    assert export.validate_external_sources([official_source()], DRAIN_GAMES) == []


@pytest.mark.parametrize(
    ("registry", "fragment"),
    [
        pytest.param([official_source(), official_source()], "mae-pilas: ID repetido", id="repeated-id"),
        pytest.param([official_source(supports="")], "mae-pilas: faltan supports", id="missing-field"),
        pytest.param(
            [official_source(url="http://www.ambiente.gob.ec/pilas")],
            "mae-pilas: la URL tiene que ser https y de una página oficial",
            id="not-https",
        ),
        pytest.param(
            [official_source(url="https://www.eluniverso.com/pilas")],
            "mae-pilas: la URL tiene que ser https y de una página oficial",
            id="not-official",
        ),
        pytest.param(
            [official_source(url="https://gob.ec.ejemplo.com/pilas")],
            "mae-pilas: la URL tiene que ser https y de una página oficial",
            id="lookalike-domain",
        ),
        pytest.param([official_source(checked="5/12/2026")], "mae-pilas: «checked» va como AAAA-MM-DD", id="checked-format"),
        pytest.param([official_source(), official_source(id="sin-uso")], "sin-uso: ningún reto la cita", id="unused"),
    ],
)
def test_validate_external_sources_reports_each_check(registry: list[dict[str, Any]], fragment: str) -> None:
    assert_single_error(export.validate_external_sources(registry, DRAIN_GAMES), fragment)


def test_a_gob_ec_page_is_official() -> None:
    registry = [official_source(url="https://www.ecuadorencifras.gob.ec/hogares/")]
    assert export.validate_external_sources(registry, DRAIN_GAMES) == []


def test_retired_activities_must_exist_in_the_newspaper() -> None:
    raw_games = [{"id": "A5", "activities": [{"id": "A5-maze"}]}]
    overlay = {"_nota": "texto", "A5-maze": {"retired": True}, "A5-fantasma": {"retired": True}}

    assert export.validate_retired(overlay, raw_games) == [
        "app/game_overlay.json: la actividad retirada A5-fantasma no existe en el periódico"
    ]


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
    missions: dict[str, tuple[str, str]] | None = None,
) -> list[str]:
    return export.validate_lessons(
        [export.build_lesson(raw, LIBRARY) for raw in raw_lessons],
        LIBRARY,
        river_ids={"malacatos"},
        trivia_lessons=trivia or {},
        river_lessons=rivers or {},
        mission_lessons=missions or {},
    )


def lesson_b(**fields: Any) -> dict[str, Any]:
    """Otra lección válida, con su propia pregunta."""
    base = {
        "id": "leccion-b",
        "order": 2,
        "steps": [TEXT_STEP, {"type": "question_block", "questionIds": ["q-2"]}],
        "questions": [question(id="q-2")],
    }
    return raw_lesson(**{**base, **fields})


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
    assert lesson_errors(raw_lesson(), lesson_b()) == []
    assert_single_error(lesson_errors(raw_lesson(), raw_lesson(order=2)), "leccion-a: ID de lección repetido")
    assert_single_error(
        lesson_errors(raw_lesson(), lesson_b(order=1)),
        "leccion-b: otra lección ya tiene el orden 1",
    )


def test_a_question_belongs_to_a_single_lesson() -> None:
    # El ID de la pregunta es el refId de question_answered: repetido, la segunda no suma.
    assert_single_error(
        lesson_errors(raw_lesson(), lesson_b(steps=[TEXT_STEP, QUESTIONS_STEP], questions=[question()])),
        "leccion-b: la pregunta q-1 ya está en la lección leccion-a",
    )


def test_missions_point_to_lessons_that_exist() -> None:
    assert lesson_errors(raw_lesson(), missions={"mision-a": ("quiz_completed", "leccion-a")}) == []
    assert_single_error(
        lesson_errors(raw_lesson(), missions={"mision-z": ("lesson_completed", "leccion-z")}),
        "app/gamification.json: la misión mision-z pide la lección leccion-z, que no existe",
    )
    assert_single_error(
        lesson_errors(raw_lesson(steps=[TEXT_STEP], questions=[]), missions={"mision-a": ("quiz_completed", "leccion-a")}),
        "la misión mision-a pide la trivia de leccion-a, que no tiene preguntas",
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


# --- export_app_content: niveles y tope diario (ADR-0036) --------------------


def gamification(**fields: Any) -> dict[str, Any]:
    """Reglas válidas: tres niveles, una insignia de nivel y el tope diario."""
    base: dict[str, Any] = {
        "levels": [
            {"level": 1, "name": "Gota", "minPoints": 0, "description": "El primer paso."},
            {"level": 2, "name": "Vertiente", "minPoints": 100, "description": "Aquí nace el agua."},
            {"level": 3, "name": "Quebrada", "minPoints": 250, "description": "Baja por la ladera."},
        ],
        "badges": [{"id": "nivel-3", "rule": {"level": 3}}],
        "repeatCap": {"daily": 100, "eventTypes": ["quiz_completed", "game_completed"]},
    }
    return {**base, **fields}


def test_valid_levels_and_cap_pass() -> None:
    assert export.validate_gamification(gamification()) == []
    assert export.validate_gamification(gamification(repeatCap=None)) == [], "Sin tope también vale"


@pytest.mark.parametrize(
    ("levels", "error"),
    [
        ([], "no hay niveles"),
        (
            [{"level": 1, "name": "Gota", "minPoints": 0, "description": "a"}, {"level": 3, "name": "B", "minPoints": 9, "description": "b"}],
            "los niveles se numeran de 1 en 1 desde el 1, y vienen [1, 3]",
        ),
        ([{"level": 1, "name": "Gota", "minPoints": 10, "description": "a"}], "el nivel 1 empieza en 0 Gotas XP"),
        (
            [{"level": 1, "name": "Gota", "minPoints": 0, "description": "a"}, {"level": 2, "name": "B", "minPoints": 0, "description": "b"}],
            "cada nivel pide más Gotas XP que el anterior",
        ),
        ([{"level": 1, "name": "Gota", "minPoints": 0, "description": " "}], "el nivel 1 necesita nombre y descripción"),
    ],
    ids=["vacía", "salta un número", "no empieza en 0", "umbral repetido", "sin descripción"],
)
def test_the_level_ladder_is_checked(levels: list[dict[str, Any]], error: str) -> None:
    assert_single_error(export.validate_gamification(gamification(levels=levels, badges=[])), error)


def test_a_level_badge_needs_a_level_that_exists() -> None:
    assert_single_error(
        export.validate_gamification(gamification(badges=[{"id": "nivel-9", "rule": {"level": 9}}])),
        "la insignia nivel-9 pide el nivel 9, que no existe",
    )


@pytest.mark.parametrize(
    ("cap", "error"),
    [
        ({"daily": 0, "eventTypes": ["quiz_completed"]}, "el tope diario es un entero mayor que 0"),
        ({"daily": 100, "eventTypes": []}, "el tope diario no dice a qué eventos se aplica"),
        ({"daily": 100, "eventTypes": ["lesson_completed"]}, "lesson_completed no se repite, así que no lleva tope diario"),
    ],
    ids=["tope cero", "sin eventos", "evento que no se repite"],
)
def test_the_daily_cap_is_checked(cap: dict[str, Any], error: str) -> None:
    assert_single_error(export.validate_gamification(gamification(repeatCap=cap)), error)


def test_repeatable_events_are_the_dated_client_events() -> None:
    """El exportador no importa el backend: su lista tiene que seguir a `event_ids`."""
    sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
    from app.services.event_ids import CLIENT_TYPES

    dated = {event_type for event_type, has_date in CLIENT_TYPES.items() if has_date}
    assert dated - {"daily_login"} == export.REPEATABLE_EVENTS


# --- export_app_content: fotos de los ríos (ADR-0033) -------------------------


def photo(**changes: Any) -> dict[str, Any]:
    return {
        "asset": "assets/images/img_rio_prueba_1.webp",
        "alt": "El río entre árboles.",
        "author": "Ana",
        "license": "CC BY-SA 4.0",
        "licenseUrl": "https://creativecommons.org/licenses/by-sa/4.0/",
        "sourceUrl": "https://commons.wikimedia.org/wiki/File:Rio.jpg",
        **changes,
    }


def photo_errors(tmp_path: Path, *photos: dict[str, Any], size: int = 1024) -> list[str]:
    image = tmp_path / "assets" / "images" / "img_rio_prueba_1.webp"
    image.parent.mkdir(parents=True, exist_ok=True)
    image.write_bytes(b"0" * size)
    return export.validate_river_photos([{"id": "malacatos", "photos": list(photos)}], app_dir=tmp_path)


@pytest.mark.parametrize("license_name", ["CC BY-SA 4.0", "CC BY 2.0", "CC0 1.0", "Dominio público"])
def test_free_licenses_with_credit_are_accepted(tmp_path: Path, license_name: str) -> None:
    assert photo_errors(tmp_path, photo(license=license_name, changes="Recortada")) == []


def test_a_river_without_photos_is_valid() -> None:
    assert export.validate_river_photos([{"id": "zamora"}]) == []


@pytest.mark.parametrize(
    ("bad", "fragment"),
    [
        ({"license": "CC BY-NC-SA 2.0"}, "no permite cualquier uso"),
        ({"license": "CC BY-ND 4.0"}, "no permite cualquier uso"),
        ({"author": ""}, "faltan author"),
        ({"alt": None}, "faltan alt"),
        ({"sourceUrl": "http://flickr.com/x"}, "«sourceUrl» tiene que ser una URL https"),
        ({"asset": "assets/images/img_rio_otra.webp"}, "no existe assets/images/img_rio_otra.webp"),
        ({"asset": "assets/content/rio.jpg"}, "tiene que ser un .webp de assets/images/"),
        ({"credit": "Ana"}, "campos desconocidos credit"),
    ],
)
def test_validate_river_photos_reports_each_check(tmp_path: Path, bad: dict[str, Any], fragment: str) -> None:
    assert_single_error(photo_errors(tmp_path, photo(**bad)), fragment)


def test_a_photo_cannot_be_too_heavy_or_repeated(tmp_path: Path) -> None:
    assert_single_error(photo_errors(tmp_path, photo(), size=export.PHOTO_MAX_BYTES + 1), "supera los 350 KB")
    assert_single_error(photo_errors(tmp_path, photo(), photo()), "ya se usa en otra foto")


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
        "lessons": 14,
        "lessons/*/questions": 42,
        "config": 2,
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

    assert set(config) == {"gamification", "flood_watch"}
    assert {"points", "levels", "badges", "missions", "contentRewards"} <= set(config["gamification"])
    # Los tramos de las alertas de crecida van tal cual (ADR-0031).
    assert config["flood_watch"] == json.loads((seed.DEFAULT_SEED_DIR / "app" / "flood_watch.json").read_text(encoding="utf-8"))
    assert not any(key.startswith("_") for key in config["gamification"])


def test_dry_run_lists_the_config_document() -> None:
    result = run_seed("--project", "demo-guardianes", "--dry-run")

    assert result.returncode == 0, result.stderr
    assert "config/gamification" in result.stdout


def test_the_packaged_reaches_are_the_watched_ones() -> None:
    # ADR-0039: el modo local pide el caudal de los mismos tramos, con los mismos umbrales.
    watched = json.loads((seed.DEFAULT_SEED_DIR / "app" / "flood_watch.json").read_text(encoding="utf-8"))["reaches"]
    packaged = export.build_all()["flow_reaches.json"]

    assert [reach["id"] for reach in packaged] == [reach["id"] for reach in watched]
    for mine, theirs in zip(packaged, watched, strict=True):
        assert mine == {field: theirs[field] for field in ("id", "riverId", "label", "geoglowsRiverId", "sectorIds", "thresholds")}


@pytest.mark.parametrize(
    ("reach", "fragment"),
    [
        ({"id": "t", "riverId": "napo", "sectorIds": []}, "un río que no existe: napo"),
        ({"id": "t", "riverId": "jipiro", "sectorIds": ["Z9"]}, "el sector Z9, que no existe"),
    ],
)
def test_a_reach_of_an_unknown_place_is_rejected(reach: dict[str, Any], fragment: str) -> None:
    errors = export.validate_flow_reaches([reach], [{"id": "jipiro"}], [{"id": "C1"}])

    assert_single_error(errors, fragment)


def test_marked_content_becomes_the_content_rewards() -> None:
    # ADR-0027: lo marcado con priority/ecoPriority «high» es lo que da Gotas XP al consultarlo.
    rivers = [{"id": "malacatos", "priority": "high", "ecoPriority": "high"}, {"id": "jipiro"}]
    sectors = [{"id": "A1", "priority": "high"}, {"id": "A2"}]

    assert export.content_rewards(rivers, sectors) == {
        "A1": "river_story",
        "eco-malacatos": "eco_report",
        "malacatos": "river_story",
    }


def test_real_content_rewards_reach_the_backend_rules() -> None:
    rewards = export.build_all()["gamification.json"]["contentRewards"]

    assert len(rewards) == 19
    assert {rewards["A1"], rewards["malacatos"], rewards["eco-zamora"]} == {"river_story", "eco_report"}


@pytest.mark.parametrize(
    ("rivers", "sectors", "fragment"),
    [
        ([{"id": "malacatos", "priority": "alta"}], [], "«priority» solo puede ser"),
        ([{"id": "malacatos", "ecoPriority": True}], [], "«ecoPriority» solo puede ser"),
        ([{"id": "A1"}], [{"id": "A1"}], "comparten ID"),
    ],
    ids=["prioridad desconocida", "ecoPriority no es texto", "río y sector con el mismo ID"],
)
def test_validate_priorities_reports_each_check(rivers: list[dict], sectors: list[dict], fragment: str) -> None:
    assert_single_error(export.validate_priorities(rivers, sectors), fragment)
