"""Una pasada de vigilancia de crecidas (ADR-0031) y de advertencias del INAMHI (ADR-0032) fuera de la API.

Hace lo mismo que `POST /notify/flood-check`, también guardar el caudal de cada tramo en
`riverFlows/` para la app (ADR-0039). Lo usa el cron de GitHub Actions mientras la API no
esté en Render, y sirve para probar a mano.

Uso (desde backend/):
    # Ver qué pasaría hoy, sin Firestore ni credenciales: lee firebase/seeds/app/flood_watch.json
    python scripts/flood_check.py --dry-run

    # Contra el emulador (crea las alertas y guarda el caudal; el push solo queda en el log)
    python scripts/flood_check.py --project guardianes-del-rio-dev --emulator

    # Contra un proyecto real, con GOOGLE_APPLICATION_CREDENTIALS (crea, guarda y envía por FCM)
    python scripts/flood_check.py --project guardianes-del-rio-dev
"""

from __future__ import annotations

import argparse
import json
import os
import sys
from datetime import UTC, datetime
from pathlib import Path
from typing import Any

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

DEFAULT_CONFIG = Path(__file__).resolve().parents[2] / "firebase" / "seeds" / "app" / "flood_watch.json"
DEFAULT_EMULATOR_HOST = "127.0.0.1:8080"


class FileConfigStore:
    """Solo para `--dry-run` sin Firestore: lee la configuración de un archivo."""

    def __init__(self, path: Path) -> None:
        self._path = path

    def get_config(self) -> dict[str, Any] | None:
        with self._path.open(encoding="utf-8") as f:
            return json.load(f)

    def exists(self, alert_id: str) -> bool:
        return False

    def create_once(self, alert_id: str, data: dict[str, Any]) -> bool:
        raise RuntimeError("FileConfigStore no escribe: úsalo solo con --dry-run")

    def was_pushed(self, alert_id: str) -> bool:
        return False

    def mark_pushed(self, alert_id: str, at: datetime) -> None:
        raise RuntimeError("FileConfigStore no escribe: úsalo solo con --dry-run")


def main() -> int:
    parser = argparse.ArgumentParser(description="Revisa el pronóstico de GEOGLOWS y el feed CAP del INAMHI, y crea las alertas de crecida.")
    parser.add_argument("--project", help="ID del proyecto Firebase (ej. guardianes-del-rio-dev)")
    parser.add_argument("--emulator", action="store_true", help=f"Usar el emulador ({DEFAULT_EMULATOR_HOST})")
    parser.add_argument("--dry-run", action="store_true", help="Calcular niveles sin escribir ni enviar")
    parser.add_argument(
        "--config",
        type=Path,
        default=None,
        help="Con --dry-run: leer la configuración de este archivo (por defecto el seed) en vez de Firestore",
    )
    args = parser.parse_args()
    for stream in (sys.stdout, sys.stderr):
        if hasattr(stream, "reconfigure"):
            stream.reconfigure(errors="replace")

    if args.project:
        os.environ["FIREBASE_PROJECT_ID"] = args.project
    if args.emulator:
        os.environ.setdefault("FIRESTORE_EMULATOR_HOST", DEFAULT_EMULATOR_HOST)

    from app.config import get_settings
    from app.services.flood_watch import OFFICIAL_SOURCE, PUSH_FAILED, FloodWatchService
    from app.services.hydrology import GeoglowsClient
    from app.services.official_alerts import InamhiCapClient
    from app.services.push import LogMessenger

    settings = get_settings()
    provider = GeoglowsClient(settings.geoglows_base_url, timeout_seconds=settings.geoglows_timeout_seconds)
    official = InamhiCapClient(settings.inamhi_cap_feed_url, timeout_seconds=settings.inamhi_timeout_seconds)
    use_file = args.dry_run and (args.config is not None or not args.project)
    if use_file:
        service = FloodWatchService(
            provider, FileConfigStore(args.config or DEFAULT_CONFIG), LogMessenger(), official
        )
    else:
        if not args.project:
            parser.error("--project es obligatorio salvo con --dry-run")
        from app.dependencies import get_flood_watch_service

        service = get_flood_watch_service()

    summary = service.check(datetime.now(UTC), dry_run=args.dry_run)
    if not summary.enabled:
        print("La vigilancia está apagada o no hay config/flood_watch.")
        return 0
    for result in summary.results:
        when = result.peak_at.isoformat() if result.peak_at else "-"
        if result.reach_id == OFFICIAL_SOURCE:  # advertencia del INAMHI: no hay caudal, hay inicio
            what = f"desde {when}"
        else:
            flow = f"{result.peak_flow:.1f} m3/s" if result.peak_flow is not None else "-"
            what = f"pico={flow:12} a las {when}"
        print(f"{result.reach_id:18} {result.status:13} nivel={result.level or '-':8} {what} {result.detail or ''}")
    failed = summary.count("failed")
    unsent = sum(1 for result in summary.results if (result.detail or "").startswith(PUSH_FAILED))
    saved = sum(1 for result in summary.results if result.flow_saved is True)
    unsaved = sum(1 for result in summary.results if result.flow_saved is False)
    print(
        f"Revisados: {len(summary.results)} | creadas: {summary.count('created')} | "
        f"reenviadas: {summary.count('resent')} | fallidos: {failed} | push sin enviar: {unsent} | "
        f"caudales guardados: {saved} | sin guardar: {unsaved}"
    )
    # Un tramo sin pronóstico, un aviso sin enviar o un caudal sin guardar deja el job en
    # rojo: es información de seguridad y alguien tiene que enterarse. La pasada siguiente
    # lo reintenta.
    return 1 if failed or unsent or unsaved else 0


if __name__ == "__main__":
    sys.exit(main())
