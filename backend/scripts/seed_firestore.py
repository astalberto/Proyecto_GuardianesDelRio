"""Carga el contenido editorial del periódico (firebase/seeds/) en Cloud Firestore.

Uso:
    # 1) Emulador local (no necesita credenciales)
    python scripts/seed_firestore.py --project guardianes-del-rio-dev --emulator

    # 2) Proyecto real (dev o prod) con la service account
    set GOOGLE_APPLICATION_CREDENTIALS=C:\\ruta\\service-account-dev.json   (Windows)
    export GOOGLE_APPLICATION_CREDENTIALS=/ruta/service-account-dev.json     (macOS/Linux)
    python scripts/seed_firestore.py --project guardianes-del-rio-dev

    # Ver qué se subiría sin escribir nada
    python scripts/seed_firestore.py --project guardianes-del-rio-dev --dry-run

Es idempotente: cada documento tiene un ID fijo (A1, sur, home…) y se escribe con set(),
así que correrlo varias veces sobrescribe en lugar de duplicar.

`sectors`, `games` y `lessons` se suben con la forma de la app, la misma que genera
export_app_content.py: con la privacidad aplicada, los textos de nivel 1 y
`schemaVersion`. Las preguntas de cada lección van en `lessons/{id}/questions`
(ADR-0019). También sube `config/gamification`, las reglas provisionales de Gotas
XP que lee el backend, y `config/flood_watch`, los tramos y umbrales de las alertas
de crecida (ADR-0031). `zones` y `content` van tal cual (ADR-0021).
"""

from __future__ import annotations

import argparse
import json
import os
import sys
from pathlib import Path
from typing import Any, NoReturn

import export_app_content as export

DEFAULT_SEED_DIR = Path(__file__).resolve().parents[2] / "firebase" / "seeds"
DEFAULT_EMULATOR_HOST = "127.0.0.1:8080"
MAX_DOC_BYTES = 1_000_000  # Firestore admite hasta ~1 MiB por documento
BATCH_LIMIT = 500


class SeedError(Exception):
    """Errores de forma del seed (archivo ausente, JSON mal formado, falta de `id`…).

    Se informan como la lista de errores de siempre, nunca como un traceback,
    para que quien edita el seed vea qué archivo arreglar.
    """

    def __init__(self, errors: list[str]) -> None:
        super().__init__("; ".join(errors))
        self.errors = errors


def load_json(path: Path) -> Any:
    with path.open(encoding="utf-8") as f:
        return json.load(f)


def build_documents(seed_dir: Path, include_review: bool = False) -> list[tuple[str, str, dict]]:
    """Devuelve una lista de (colección, id, datos) a partir de los archivos del seed.

    Lanza `SeedError` con todos los errores de forma juntos, cada uno con el
    archivo que hay que arreglar.
    """
    docs: list[tuple[str, str, dict]] = []
    errors: list[str] = []

    def read(relative: str) -> Any:
        try:
            return load_json(seed_dir / relative)
        except FileNotFoundError:
            errors.append(f"{relative}: no existe")
        except UnicodeDecodeError:
            errors.append(f"{relative}: no está en UTF-8")
        except json.JSONDecodeError as exc:
            errors.append(f"{relative}: JSON mal formado en la línea {exc.lineno}, columna {exc.colno} ({exc.msg})")
        return None

    def read_list(relative: str) -> list[Any]:
        value = read(relative)
        if value is None:
            return []
        if not isinstance(value, list):
            errors.append(f"{relative}: debe ser una lista de documentos")
            return []
        return value

    def add(collection: str, source: str, data: Any, doc_id: str | None = None) -> None:
        if not isinstance(data, dict):
            errors.append(f"{source}: cada documento debe ser un objeto JSON")
            return
        doc_id = doc_id or data.get("id")
        if not isinstance(doc_id, str):
            errors.append(f"{source}: falta el campo «id»")
            return
        docs.append((collection, doc_id, data))

    for i, zone in enumerate(read_list("zones.json")):
        add("zones", f"zones.json[{i}]", zone)

    for path in sorted((seed_dir / "sectors").glob("*.json")):
        relative = f"sectors/{path.name}"
        sector = read(relative)
        if sector is None:
            continue
        if isinstance(sector, dict) and not include_review:
            sector.pop("dataQuality", None)  # notas internas: no deben llegar a la app
        add("sectors", relative, sector)

    for i, game in enumerate(read_list("games.json")):
        add("games", f"games.json[{i}]", game)

    for doc_id in ("home", "about"):
        relative = f"{doc_id}.json"
        data = read(relative)
        if data is not None:
            add("content", relative, data, doc_id=doc_id)

    if errors:
        raise SeedError(errors)
    return docs


def app_documents(seed_dir: Path, raw_docs: list[tuple[str, str, dict]]) -> tuple[list[tuple[str, str, dict]], list[str]]:
    """Cambia `sectors` y `games` por su forma de la app y suma `lessons` y `config/gamification` (ADR-0021).

    Devuelve los documentos a subir y los errores de export_app_content.validate()
    (privacidad, juegos, ubicaciones). Lanza `export.ContentError` si un archivo de
    firebase/seeds/app/ no se puede leer.
    """
    content = export.build_all(seed_dir)
    errors = export.validate(content, seed_dir)
    docs = [doc for doc in raw_docs if doc[0] not in ("sectors", "games")]
    docs += [("sectors", sector["id"], sector) for sector in content["sectors.json"]]
    docs += [("games", game["id"], game) for game in content["games.json"]]
    # Lecciones (ADR-0019): el documento sin sus preguntas, que van en lessons/{id}/questions.
    for lesson in content["lessons.json"]:
        docs.append(("lessons", lesson["id"], {k: v for k, v in lesson.items() if k != "questions"}))
        docs += [(f"lessons/{lesson['id']}/questions", q["id"], q) for q in lesson["questions"]]
    docs.append(("config", "gamification", content["gamification.json"]))
    # Tramos y umbrales de las alertas de crecida (ADR-0031). Solo los lee el backend.
    flood_watch = seed_dir / "app" / "flood_watch.json"
    if flood_watch.exists():
        docs.append(("config", "flood_watch", load_json(flood_watch)))
    return docs, errors


def find_nested_arrays(value: Any, path: str = "") -> list[str]:
    """Firestore no admite arrays directamente dentro de arrays."""
    problems: list[str] = []
    if isinstance(value, dict):
        for key, child in value.items():
            problems += find_nested_arrays(child, f"{path}.{key}" if path else key)
    elif isinstance(value, list):
        for i, child in enumerate(value):
            if isinstance(child, list):
                problems.append(f"{path}[{i}]")
            problems += find_nested_arrays(child, f"{path}[{i}]")
    return problems


def validate(docs: list[tuple[str, str, dict]]) -> list[str]:
    errors: list[str] = []
    seen: set[tuple[str, str]] = set()
    zone_ids = {doc_id for col, doc_id, _ in docs if col == "zones"}
    sector_ids = {doc_id for col, doc_id, _ in docs if col == "sectors"}

    for col, doc_id, data in docs:
        key = (col, doc_id)
        if key in seen:
            errors.append(f"ID duplicado: {col}/{doc_id}")
        seen.add(key)
        if "/" in doc_id or not doc_id.strip():
            errors.append(f"ID inválido: {col}/{doc_id!r}")
        size = len(json.dumps(data, ensure_ascii=False).encode("utf-8"))
        if size > MAX_DOC_BYTES:
            errors.append(f"{col}/{doc_id} pesa {size} bytes (límite ~1 MiB)")
        for p in find_nested_arrays(data):
            errors.append(f"{col}/{doc_id}: array dentro de array en {p}")
        if col == "sectors" and data.get("zoneId") not in zone_ids:
            errors.append(f"sectors/{doc_id}: zoneId '{data.get('zoneId')}' no existe")
        if col == "sectors":
            for testimony in data.get("testimonies", []):
                age = testimony.get("age")
                if age is None:
                    continue
                if isinstance(age, bool) or not isinstance(age, int):
                    # "12" o 12.0 se saltarían la regla de menores (CLAUDE.md, regla 7).
                    errors.append(f"sectors/{doc_id}: la edad de un testimonio debe ser un número entero, no {age!r}")
                elif age < 18:
                    errors.append(f"sectors/{doc_id}: un testimonio de menor lleva edad exacta; usa alias y ageRange")
        if col == "zones":
            for sid in data.get("sectorIds", []):
                if sid not in sector_ids:
                    errors.append(f"zones/{doc_id}: sector '{sid}' no existe")
    return errors


def get_client(project: str, emulator: bool):
    if emulator:
        os.environ.setdefault("FIRESTORE_EMULATOR_HOST", DEFAULT_EMULATOR_HOST)
        from google.auth.credentials import AnonymousCredentials
        from google.cloud import firestore

        return firestore.Client(project=project, credentials=AnonymousCredentials())

    if os.environ.get("FIRESTORE_EMULATOR_HOST"):
        sys.exit(
            "FIRESTORE_EMULATOR_HOST está definido pero no usaste --emulator. "
            "Quítalo (o usa --emulator) para no confundir destino."
        )
    if not os.environ.get("GOOGLE_APPLICATION_CREDENTIALS"):
        sys.exit("Define GOOGLE_APPLICATION_CREDENTIALS con la ruta del JSON de la service account.")

    import firebase_admin
    from firebase_admin import credentials
    from firebase_admin import firestore as admin_firestore

    app = firebase_admin.initialize_app(credentials.ApplicationDefault(), {"projectId": project})
    return admin_firestore.client(app)


#: Cuenta de prueba que el seed crea en el emulador de Auth, ya verificada, para entrar
#: directo (Postman, la app): solo existe en el emulador, nunca en un proyecto real.
TEST_ACCOUNT = {"email": "prueba@guardianes.test", "password": "prueba123"}
DEFAULT_AUTH_EMULATOR_HOST = "127.0.0.1:9099"


def seed_test_account(project: str) -> str:
    """Crea la cuenta de prueba en el emulador de Auth y devuelve qué pasó, para mostrarlo.

    Usa la llave de administrador del emulador (`Bearer owner`), que permite crearla con el
    correo ya verificado. Si ya existe no hace nada; si el emulador no responde, lo dice
    sin cortar el seed del contenido.
    """
    import urllib.error
    import urllib.request

    host = os.environ.get("FIREBASE_AUTH_EMULATOR_HOST", DEFAULT_AUTH_EMULATOR_HOST)
    request = urllib.request.Request(
        f"http://{host}/identitytoolkit.googleapis.com/v1/projects/{project}/accounts",
        data=json.dumps({**TEST_ACCOUNT, "emailVerified": True}).encode(),
        headers={"Content-Type": "application/json", "Authorization": "Bearer owner"},
        method="POST",
    )
    try:
        with urllib.request.urlopen(request, timeout=5):
            return f"✅ creada: {TEST_ACCOUNT['email']} / {TEST_ACCOUNT['password']}"
    except urllib.error.HTTPError as exc:
        if "EMAIL_EXISTS" in exc.read().decode(errors="replace"):
            return f"✅ ya existía: {TEST_ACCOUNT['email']} / {TEST_ACCOUNT['password']}"
        return f"⚠️ no se pudo crear (HTTP {exc.code})"
    except OSError:
        return f"⚠️ el emulador de Auth no responde en {host}: no se creó"


def _fail(errors: list[str]) -> NoReturn:
    print("❌ El seed tiene errores, no se subió nada:")
    for e in errors:
        print("  -", e)
    sys.exit(1)


def main() -> None:
    parser = argparse.ArgumentParser(description="Sube el seed editorial a Firestore.")
    parser.add_argument("--project", required=True, help="ID del proyecto Firebase (ej. guardianes-del-rio-dev)")
    parser.add_argument("--emulator", action="store_true", help=f"Escribir en el emulador ({DEFAULT_EMULATOR_HOST})")
    parser.add_argument("--seed-dir", type=Path, default=DEFAULT_SEED_DIR, help="Carpeta con los JSON")
    parser.add_argument("--dry-run", action="store_true", help="Validar y listar sin escribir")
    parser.add_argument("--yes", action="store_true", help="No pedir confirmación al escribir en un proyecto real")
    args = parser.parse_args()

    # En una consola de Windows con salida redirigida (cp1252) el "❌" no se puede
    # escribir: se reemplaza en vez de cortar el mensaje con un traceback.
    for stream in (sys.stdout, sys.stderr):
        if hasattr(stream, "reconfigure"):
            stream.reconfigure(errors="replace")

    try:
        raw_docs = build_documents(args.seed_dir)
    except SeedError as exc:
        _fail(exc.errors)
    errors = validate(raw_docs)
    if errors:
        _fail(errors)
    try:
        docs, content_errors = app_documents(args.seed_dir, raw_docs)
    except export.ContentError as exc:
        _fail([str(exc)])
    except KeyError as exc:
        _fail([f"Falta {exc} para armar el contenido de la app: revisa firebase/seeds/app/"])
    errors = content_errors + validate(docs)
    if errors:
        _fail(errors)

    target = f"emulador {os.environ.get('FIRESTORE_EMULATOR_HOST', DEFAULT_EMULATOR_HOST)}" if args.emulator else "Firestore REAL"
    print(f"Proyecto: {args.project} · Destino: {target}")
    counts: dict[str, int] = {}
    for col, _, _ in docs:
        counts[col] = counts.get(col, 0) + 1
    print("Documentos:", ", ".join(f"{c}={n}" for c, n in counts.items()), f"(total {len(docs)})")

    if args.dry_run:
        for col, doc_id, _ in docs:
            print(f"  {col}/{doc_id}")
        print("Dry run: no se escribió nada.")
        return

    if not args.emulator and not args.yes:
        answer = input(f"¿Escribir {len(docs)} documentos en '{args.project}'? Escribe el ID del proyecto para confirmar: ")
        if answer.strip() != args.project:
            sys.exit("Cancelado.")

    from google.cloud.firestore import SERVER_TIMESTAMP

    db = get_client(args.project, args.emulator)
    batch = db.batch()
    pending = 0
    for col, doc_id, data in docs:
        batch.set(db.collection(col).document(doc_id), {**data, "updatedAt": SERVER_TIMESTAMP})
        pending += 1
        if pending == BATCH_LIMIT:
            batch.commit()
            batch, pending = db.batch(), 0
    if pending:
        batch.commit()

    # Verificación: leer de vuelta cuántos documentos hay por colección
    for col, expected in counts.items():
        ids = {doc_id for c, doc_id, _ in docs if c == col}
        found = {d.id for d in db.collection(col).stream()}
        missing = ids - found
        status = "✅" if not missing else f"❌ faltan {sorted(missing)}"
        print(f"  {col}: {len(ids & found)}/{expected} {status}")
    print("Listo.")


if __name__ == "__main__":
    main()
