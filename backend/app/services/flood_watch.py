"""Vigilancia de crecidas con el pronóstico de GEOGLOWS (ADR-0031, RF-10).

Cada pasada (cron cada 3 horas) hace esto con cada tramo de `config/flood_watch`:
1. pide el pronóstico de caudal y toma el pico de la mediana dentro del horizonte;
2. lo compara con los umbrales del tramo: `warning` (5 años de periodo de retorno) o
   `watch` (2 años);
3. si alcanza uno, crea una sola vez `alerts/{yyyymmdd}_{tramo}_{nivel}`, con el día
   del pico en hora de Ecuador, y avisa por FCM al tema `flood-alerts`. Repetir la
   pasada no crea ni reenvía nada (idempotencia por create-only, como los eventos);
   si el push había fallado, la pasada siguiente lo reintenta hasta marcar `pushedAt`.

Una `watch` no se envía si hay `warning` para el mismo día de pico o el anterior. El
fallo de un tramo no detiene a los demás. Las alertas no llevan ningún dato personal (regla 7) y salen a
cualquier hora: son la excepción al horario silencioso de 20:00 a 07:00.
"""

from __future__ import annotations

import logging
import math
from dataclasses import dataclass, field
from datetime import date, datetime, timedelta
from typing import Any, Protocol

from app.errors import ApiError
from app.services.hydrology import FlowPoint, ProviderError, StreamflowProvider
from app.services.points_engine import local_day
from app.services.push import PushMessenger

logger = logging.getLogger("guardianes.flood_watch")

#: Tema de FCM al que se suscribe la app. Es contrato entre los dos (API_CONTRACTS).
FLOOD_TOPIC = "flood-alerts"
#: Los puntos del pronóstico van cada 3 horas: se acepta el último que ya pasó.
_STEP = timedelta(hours=3)
#: Una alerta sigue vigente hasta 12 horas después del pico pronosticado.
_VALID_AFTER_PEAK = timedelta(hours=12)
LEVELS = ("watch", "warning")
#: Marca del detalle de un resultado cuyo push falló (el script la usa para fallar).
PUSH_FAILED = "push no enviado"


@dataclass(frozen=True)
class Reach:
    id: str
    river_id: str
    label: str
    geoglows_river_id: int
    sector_ids: tuple[str, ...]
    watch: float
    warning: float


@dataclass(frozen=True)
class FloodWatchConfig:
    enabled: bool
    horizon_hours: int
    reaches: tuple[Reach, ...]


@dataclass
class ReachResult:
    reach_id: str
    status: str  # "quiet", "created", "resent", "skipped", "failed", "would_create"
    level: str | None = None
    peak_flow: float | None = None
    peak_at: datetime | None = None
    alert_id: str | None = None
    detail: str | None = None


@dataclass
class FloodCheckSummary:
    enabled: bool
    dry_run: bool
    results: list[ReachResult] = field(default_factory=list)

    def count(self, status: str) -> int:
        return sum(1 for result in self.results if result.status == status)


class AlertStore(Protocol):
    def get_config(self) -> dict[str, Any] | None: ...

    def exists(self, alert_id: str) -> bool: ...

    def create_once(self, alert_id: str, data: dict[str, Any]) -> bool: ...

    def was_pushed(self, alert_id: str) -> bool: ...

    def mark_pushed(self, alert_id: str, at: datetime) -> None: ...


def _positive(value: Any, where: str) -> float:
    if isinstance(value, bool) or not isinstance(value, int | float) or not math.isfinite(value) or value <= 0:
        raise ValueError(f"{where} debe ser un número positivo")
    return float(value)


def parse_config(data: dict[str, Any]) -> FloodWatchConfig:
    """Valida `config/flood_watch`. Lanza `ValueError` o `TypeError` con el campo que está mal."""
    if not isinstance(data, dict):
        raise TypeError("config/flood_watch no es un objeto")
    horizon = data.get("horizonHours", 72)
    if isinstance(horizon, bool) or not isinstance(horizon, int) or not 3 <= horizon <= 360:
        raise ValueError("horizonHours debe ser un entero entre 3 y 360")
    raw_reaches = data.get("reaches")
    if not isinstance(raw_reaches, list) or not raw_reaches:
        raise ValueError("reaches debe ser una lista con al menos un tramo")
    reaches: list[Reach] = []
    seen: set[str] = set()
    for index, raw in enumerate(raw_reaches):
        where = f"reaches[{index}]"
        if not isinstance(raw, dict):
            raise TypeError(f"{where} no es un objeto")
        reach_id = raw.get("id")
        if not isinstance(reach_id, str) or not reach_id or "/" in reach_id or "_" in reach_id:
            raise ValueError(f"{where}.id debe ser texto sin «/» ni «_»")
        if reach_id in seen:
            raise ValueError(f"{where}.id '{reach_id}' está repetido")
        seen.add(reach_id)
        river_id, label = raw.get("riverId"), raw.get("label")
        if not isinstance(river_id, str) or not river_id:
            raise ValueError(f"{where}.riverId falta")
        if not isinstance(label, str) or not label:
            raise ValueError(f"{where}.label falta")
        geoglows_id = raw.get("geoglowsRiverId")
        if isinstance(geoglows_id, bool) or not isinstance(geoglows_id, int) or geoglows_id <= 0:
            raise ValueError(f"{where}.geoglowsRiverId debe ser un entero positivo")
        sectors = raw.get("sectorIds", [])
        if not isinstance(sectors, list) or not all(isinstance(s, str) and s for s in sectors):
            raise ValueError(f"{where}.sectorIds debe ser una lista de IDs")
        thresholds = raw.get("thresholds") or {}
        watch = _positive(thresholds.get("watch"), f"{where}.thresholds.watch")
        warning = _positive(thresholds.get("warning"), f"{where}.thresholds.warning")
        if warning <= watch:
            raise ValueError(f"{where}: el umbral warning debe ser mayor que watch")
        reaches.append(Reach(reach_id, river_id, label, geoglows_id, tuple(sectors), watch, warning))
    return FloodWatchConfig(enabled=data.get("enabled") is True, horizon_hours=horizon, reaches=tuple(reaches))


def peak(points: list[FlowPoint], now: datetime, horizon_hours: int) -> FlowPoint | None:
    """El punto de mayor mediana entre el último que ya pasó y el final del horizonte."""
    start, end = now - _STEP, now + timedelta(hours=horizon_hours)
    window = [point for point in points if start <= point.at <= end]
    return max(window, key=lambda point: point.median) if window else None


def level_for(reach: Reach, flow: float) -> str | None:
    if flow >= reach.warning:
        return "warning"
    if flow >= reach.watch:
        return "watch"
    return None


def message_for(reach: Reach, level: str) -> tuple[str, str]:
    """Primero la seguridad; siempre dice que es un pronóstico y no una alerta oficial."""
    if level == "warning":
        return (
            f"Alerta de crecida en el {reach.label}",
            (
                "Se pronostica una crecida fuerte. Aléjate de la orilla y no cruces el río ni las "
                "quebradas. Es un pronóstico, no una alerta oficial: ante una emergencia llama al 911."
            ),
        )
    return (
        f"El {reach.label} podría crecer",
        (
            "El pronóstico muestra más caudal de lo habitual. Mantente lejos de la orilla. "
            "Es un pronóstico, no una alerta oficial."
        ),
    )


class FloodWatchService:
    def __init__(self, provider: StreamflowProvider, store: AlertStore, messenger: PushMessenger) -> None:
        self._provider = provider
        self._store = store
        self._messenger = messenger

    def load_config(self) -> FloodWatchConfig | None:
        data = self._store.get_config()
        if data is None:
            return None
        try:
            return parse_config(data)
        except (ValueError, TypeError) as exc:
            raise ApiError(500, "flood_config_invalid", f"config/flood_watch: {exc}") from exc

    def check(self, now: datetime, *, dry_run: bool = False) -> FloodCheckSummary:
        config = self.load_config()
        if config is None or not config.enabled:
            return FloodCheckSummary(enabled=False, dry_run=dry_run)
        summary = FloodCheckSummary(enabled=True, dry_run=dry_run)
        for reach in config.reaches:
            try:
                summary.results.append(self._check_reach(reach, config, now, dry_run))
            except ProviderError as exc:
                logger.warning("Tramo %s sin pronóstico: %s", reach.id, exc)
                summary.results.append(ReachResult(reach.id, "failed", detail=str(exc)))
        return summary

    def _check_reach(self, reach: Reach, config: FloodWatchConfig, now: datetime, dry_run: bool) -> ReachResult:
        top = peak(self._provider.forecast(reach.geoglows_river_id), now, config.horizon_hours)
        if top is None:
            raise ProviderError("el pronóstico no cubre el horizonte")
        level = level_for(reach, top.median)
        result = ReachResult(reach.id, "quiet", level=level, peak_flow=top.median, peak_at=top.at)
        if level is None:
            return result
        # El día del ID es el del pico pronosticado (hora de Ecuador), no el de la pasada:
        # el mismo pico visto durante 3 días seguidos es una sola alerta y un solo aviso.
        peak_day = local_day(top.at)
        day = peak_day.strftime("%Y%m%d")
        alert_id = f"{day}_{reach.id}_{level}"
        result.alert_id = alert_id
        if level == "watch" and self._warning_near(reach, peak_day):
            result.status, result.detail = "skipped", "ya hay una alerta mayor para esta crecida"
            return result
        if dry_run:
            result.status = "would_create"
            return result
        threshold = reach.warning if level == "warning" else reach.watch
        created = self._store.create_once(
            alert_id,
            {
                "reachId": reach.id,
                "riverId": reach.river_id,
                "label": reach.label,
                "sectorIds": list(reach.sector_ids),
                "level": level,
                "peakFlow": top.median,
                "peakAt": top.at,
                "threshold": threshold,
                "unit": "m3/s",
                "source": "geoglows",
                "modelled": True,
                "createdAt": now,
                "expiresAt": max(top.at + _VALID_AFTER_PEAK, now + _VALID_AFTER_PEAK),
                "pushedAt": None,
            },
        )
        if not created and self._store.was_pushed(alert_id):
            result.status = "skipped"
            return result
        # Recién creada, o creada en una pasada anterior cuyo push falló: se (re)envía.
        result.status = "created" if created else "resent"
        title, body = message_for(reach, level)
        try:
            self._messenger.send_to_topic(
                FLOOD_TOPIC,
                title=title,
                body=body,
                data={"type": "flood_alert", "alertId": alert_id, "riverId": reach.river_id, "level": level},
            )
        except Exception as exc:  # la alerta ya quedó en Firestore y la app la ve igual
            logger.exception("No se pudo enviar el push de %s", alert_id)
            result.detail = f"{PUSH_FAILED}: {exc}"
            return result
        self._store.mark_pushed(alert_id, now)
        return result

    def _warning_near(self, reach: Reach, peak_day: date) -> bool:
        """Una `watch` no se avisa si hay `warning` para el mismo día de pico o el anterior:
        sonaría a que el riesgo bajó cuando la crecida mayor sigue vigente."""
        return any(
            self._store.exists(f"{(peak_day - timedelta(days=back)).strftime('%Y%m%d')}_{reach.id}_warning")
            for back in (0, 1)
        )
