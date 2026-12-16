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

**Caudal estimado en la app (ADR-0039).** El mismo pronóstico que se acaba de revisar queda
en `riverFlows/{tramo}`, sin pedir nada más a GEOGLOWS. Se guarda después de la alerta y si
falla no la detiene: la app sigue mostrando el anterior, con su fecha.

**Advertencias oficiales del INAMHI (ADR-0032).** Si `config/flood_watch.official` está
encendido, la misma pasada lee el feed CAP del INAMHI:
- toma solo los mensajes vigentes cuyo polígono cubre algún sector de Loja con riesgo
  de inundación (`official.points`);
- por cada día de inicio, en hora de Ecuador, se queda con el de mayor severidad;
- crea una sola vez `alerts/{yyyymmdd}_inamhi_{nivel}`: Moderate es `watch` y Severe o
  Extreme es `warning`;
- solo envía push desde `official.pushMinSeverity` (Severe por defecto); una Moderate
  se ve en la app, pero no suena.
"""

from __future__ import annotations

import logging
import math
from dataclasses import dataclass, field
from datetime import date, datetime, timedelta
from typing import Any, Protocol

from app.errors import ApiError
from app.services.hydrology import FlowPoint, ProviderError, StreamflowProvider
from app.services.official_alerts import (
    SEVERITY_RANK,
    CapAlert,
    OfficialAlertProvider,
    contains,
)
from app.services.points_engine import ECUADOR, local_day
from app.services.push import PushMessenger

logger = logging.getLogger("guardianes.flood_watch")

#: Tema de FCM de toda Loja. Es contrato con la app (API_CONTRACTS): `flood-alerts` para
#: quien no elige zona y `flood-alerts-{zona}` para cada zona (ADR-0037).
FLOOD_TOPIC = "flood-alerts"
#: Canal de Android de importancia alta que crea la app (`MainActivity.kt`).
FLOOD_CHANNEL = "flood_alerts"
#: La zona de un sector sale de la letra de su ID (A1…A4 Sur, B1…B3 Centro, C1…C6 Norte),
#: la misma regla que `zoneOfSector` en la app.
ZONE_BY_PREFIX = {"A": "sur", "B": "centro", "C": "norte"}
ZONE_LABELS = {"sur": "Sur", "centro": "Centro", "norte": "Norte"}
#: Cierre de todos los avisos: el toque abre "Qué hacer" en la app.
TAP_HINT = "Toca para ver qué hacer."
#: Los puntos del pronóstico van cada 3 horas: se acepta el último que ya pasó.
_STEP = timedelta(hours=3)
#: Una alerta sigue vigente hasta 12 horas después del pico pronosticado.
_VALID_AFTER_PEAK = timedelta(hours=12)
LEVELS = ("watch", "warning")
#: Marca del detalle de un resultado cuyo push falló (el script la usa para fallar).
PUSH_FAILED = "push no enviado"
#: "Tramo" con el que se reportan las advertencias del INAMHI en el resumen y en el ID.
OFFICIAL_SOURCE = "inamhi"
#: Nivel de la app para cada severidad de CAP. Minor no se muestra.
_LEVEL_FOR_SEVERITY = {"Moderate": "watch", "Severe": "warning", "Extreme": "warning"}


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
class SectorPoint:
    sector_id: str
    lat: float
    lon: float


@dataclass(frozen=True)
class OfficialConfig:
    enabled: bool
    push_min_severity: str
    points: tuple[SectorPoint, ...]


@dataclass(frozen=True)
class FloodWatchConfig:
    enabled: bool
    horizon_hours: int
    reaches: tuple[Reach, ...]
    official: OfficialConfig | None = None


@dataclass
class ReachResult:
    reach_id: str
    status: str  # "quiet", "created", "resent", "skipped", "failed", "would_create"
    level: str | None = None
    peak_flow: float | None = None
    peak_at: datetime | None = None
    alert_id: str | None = None
    detail: str | None = None
    #: Si el caudal del tramo quedó en `riverFlows/`; `None` si no tocaba guardarlo.
    flow_saved: bool | None = None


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


class FlowStore(Protocol):
    """Dónde queda el caudal de cada tramo para que la app lo muestre (ADR-0039)."""

    def save(self, reach_id: str, data: dict[str, Any]) -> None: ...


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
    return FloodWatchConfig(
        enabled=data.get("enabled") is True,
        horizon_hours=horizon,
        reaches=tuple(reaches),
        official=_parse_official(data.get("official")),
    )


def _coordinate(value: Any, where: str, limit: float) -> float:
    if isinstance(value, bool) or not isinstance(value, int | float) or not math.isfinite(value) or abs(value) > limit:
        raise ValueError(f"{where} debe ser una coordenada válida")
    return float(value)


def _parse_official(raw: Any) -> OfficialConfig | None:
    """La sección `official` es opcional: sin ella no se lee el feed del INAMHI."""
    if raw is None:
        return None
    if not isinstance(raw, dict):
        raise TypeError("official no es un objeto")
    push_min = raw.get("pushMinSeverity", "Severe")
    if push_min not in SEVERITY_RANK:
        raise ValueError(f"official.pushMinSeverity debe ser una de {sorted(SEVERITY_RANK)}")
    raw_points = raw.get("points")
    if not isinstance(raw_points, list) or not raw_points:
        raise ValueError("official.points debe ser una lista con al menos un sector")
    points: list[SectorPoint] = []
    for index, point in enumerate(raw_points):
        where = f"official.points[{index}]"
        if not isinstance(point, dict):
            raise TypeError(f"{where} no es un objeto")
        sector_id = point.get("sectorId")
        if not isinstance(sector_id, str) or not sector_id:
            raise ValueError(f"{where}.sectorId falta")
        points.append(
            SectorPoint(sector_id, _coordinate(point.get("lat"), f"{where}.lat", 90), _coordinate(point.get("lon"), f"{where}.lon", 180))
        )
    return OfficialConfig(enabled=raw.get("enabled") is True, push_min_severity=push_min, points=tuple(points))


def window(points: list[FlowPoint], now: datetime, horizon_hours: int) -> list[FlowPoint]:
    """Los puntos entre el último que ya pasó y el final del horizonte."""
    start, end = now - _STEP, now + timedelta(hours=horizon_hours)
    return [point for point in points if start <= point.at <= end]


def flow_document(reach: Reach, order: int, points: list[FlowPoint], now: datetime) -> dict[str, Any]:
    """`riverFlows/{tramo}`: lo que la app necesita para dibujar el caudal (ADR-0039).

    `times` y `flows` van en paralelo, porque Firestore no admite listas dentro de listas.
    Sin ningún dato personal (regla 7)."""
    return {
        "reachId": reach.id,
        "riverId": reach.river_id,
        "label": reach.label,
        "sectorIds": list(reach.sector_ids),
        "order": order,
        "times": [point.at for point in points],
        "flows": [point.median for point in points],
        "thresholds": {"watch": reach.watch, "warning": reach.warning},
        "unit": "m3/s",
        "source": "geoglows",
        "modelled": True,
        "updatedAt": now,
    }


def level_for(reach: Reach, flow: float) -> str | None:
    if flow >= reach.warning:
        return "warning"
    if flow >= reach.watch:
        return "watch"
    return None


def zone_topic(zone: str) -> str:
    return f"{FLOOD_TOPIC}-{zone}"


def zones_of(sector_ids: tuple[str, ...] | list[str]) -> list[str]:
    """Las zonas que tocan los sectores, en el orden Sur, Centro, Norte. La letra del ID decide
    (A, B, C), como `zoneOfSector` en la app; coincide con `firebase/seeds/zones.json`."""
    found = {ZONE_BY_PREFIX.get(sector_id[:1].upper()) for sector_id in sector_ids}
    return [zone for zone in ZONE_LABELS if zone in found]


#: Un aviso listo para enviar: tema, título, texto y `data`.
PushMessage = tuple[str, str, str, dict[str, str]]


def topic_messages(
    city: tuple[str, str], zoned: dict[str, tuple[str, str]], data: dict[str, str]
) -> list[PushMessage]:
    """Uno para toda Loja y uno por zona tocada, cada uno con su `zone` en `data`.

    Cada teléfono está suscrito a un solo tema, así que nadie recibe dos veces la misma alerta.
    """
    messages: list[PushMessage] = [(FLOOD_TOPIC, *city, data)]
    for zone, (title, body) in zoned.items():
        messages.append((zone_topic(zone), title, body, {**data, "zone": zone}))
    return messages


#: Nombre y peligro de cada nivel, los mismos que muestra la app (ADR-0040).
LEVEL_NAMES = {"watch": "vigilancia", "warning": "alerta"}
DANGER = {"watch": "Peligro moderado", "warning": "Peligro alto"}


def message_for(reach: Reach, level: str, peak: FlowPoint) -> tuple[str, str]:
    """El título dice el río y el nivel; el texto empieza por qué tan peligroso es, con el pico y su
    hora (ADR-0040). Siempre dice que es un pronóstico y no una alerta oficial.

    "Río Malacatos (centro): alerta de crecida" / "Peligro alto. El pronóstico llega a 35.2 m³/s
    el 16/12 a las 16:00, más que el nivel de alerta (30.6 m³/s). Aléjate de la orilla…"
    """
    river = reach.label[:1].upper() + reach.label[1:]
    threshold = reach.warning if level == "warning" else reach.watch
    at = peak.at.astimezone(ECUADOR)
    what = (
        f"{DANGER[level]}. El pronóstico llega a {peak.median:.1f} m³/s el {at.day}/{at.month} a las "
        f"{at:%H:%M}, más que el nivel de {LEVEL_NAMES[level]} ({threshold:.1f} m³/s)."
    )
    if level == "warning":
        body = (
            f"{what} Aléjate de la orilla y no cruces el río ni las quebradas. Es un pronóstico, no una "
            f"alerta oficial: ante una emergencia llama al 911. {TAP_HINT}"
        )
    else:
        body = f"{what} Mantente lejos de la orilla. Es un pronóstico, no una alerta oficial. {TAP_HINT}"
    return f"{river}: {LEVEL_NAMES[level]} de crecida", body


def zone_message_for(reach: Reach, level: str, peak: FlowPoint, zone: str) -> tuple[str, str]:
    """Lo mismo, dicho para la zona: "Río Zamora (norte): alerta de crecida en tu zona (Norte)"."""
    title, body = message_for(reach, level, peak)
    return f"{title} en tu zona ({ZONE_LABELS[zone]})", body


def official_level(severity: str) -> str | None:
    return _LEVEL_FOR_SEVERITY.get(severity)


def official_label(alert: CapAlert) -> str:
    """"LLUVIAS Y TORMENTAS ELÉCTRICAS" → "Lluvias y tormentas eléctricas"."""
    text = alert.headline or alert.event
    return text[:1].upper() + text[1:].lower() if text.isupper() else text


def official_message(alert: CapAlert, level: str) -> tuple[str, str]:
    """Primero la seguridad. Dice de quién es la advertencia y hasta cuándo va."""
    until = alert.expires.astimezone(ECUADOR)
    title = f"Advertencia del INAMHI: {official_label(alert).lower()}"
    lead = "Lluvias fuertes en Loja" if level == "warning" else "Más lluvia de lo habitual en Loja"
    body = (
        f"{lead} hasta el {until.day}/{until.month} a las {until:%H:%M}. Aléjate de la orilla y no "
        f"cruces el río ni las quebradas. Ante una emergencia llama al 911. {TAP_HINT}"
    )
    return title, body


def official_zone_message(alert: CapAlert, level: str, zone: str) -> tuple[str, str]:
    """"Lluvias fuertes en tu zona (Norte)", con la vigencia y de quién es la advertencia."""
    until = alert.expires.astimezone(ECUADOR)
    lead = "Lluvias fuertes" if level == "warning" else "Más lluvia de lo habitual"
    body = (
        f"Advertencia del INAMHI hasta el {until.day}/{until.month} a las {until:%H:%M}. Aléjate "
        f"de la orilla y no cruces el río ni las quebradas. Ante una emergencia llama al 911. {TAP_HINT}"
    )
    return f"{lead} en tu zona ({ZONE_LABELS[zone]})", body


class FloodWatchService:
    def __init__(
        self,
        provider: StreamflowProvider,
        store: AlertStore,
        messenger: PushMessenger,
        official: OfficialAlertProvider | None = None,
        flows: FlowStore | None = None,
    ) -> None:
        self._provider = provider
        self._store = store
        self._messenger = messenger
        self._official = official
        self._flows = flows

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
        for order, reach in enumerate(config.reaches):
            try:
                forecast = self._provider.forecast(reach.geoglows_river_id)
                points = window(forecast, now, config.horizon_hours)
                result = self._check_reach(reach, points, now, dry_run)
                # Después de la alerta: guardar el caudal nunca la retrasa ni la detiene.
                if self._flows is not None and not dry_run:
                    result.flow_saved = self._save_flow(self._flows, reach, order, points, now)
                summary.results.append(result)
            except ProviderError as exc:
                logger.warning("Tramo %s sin pronóstico: %s", reach.id, exc)
                summary.results.append(ReachResult(reach.id, "failed", detail=str(exc)))
        official = config.official
        if official is not None and official.enabled and self._official is not None:
            try:
                summary.results.extend(self._check_official(official, now, dry_run))
            except ProviderError as exc:
                logger.warning("Sin advertencias del INAMHI: %s", exc)
                summary.results.append(ReachResult(OFFICIAL_SOURCE, "failed", detail=str(exc)))
        return summary

    def _save_flow(
        self, flows: FlowStore, reach: Reach, order: int, points: list[FlowPoint], now: datetime
    ) -> bool:
        try:
            flows.save(reach.id, flow_document(reach, order, points, now))
        except Exception:  # la alerta ya está creada y avisada: esto solo deja el caudal anterior
            logger.exception("No se pudo guardar el caudal de %s", reach.id)
            return False
        return True

    def _check_reach(self, reach: Reach, points: list[FlowPoint], now: datetime, dry_run: bool) -> ReachResult:
        if not points:
            raise ProviderError("el pronóstico no cubre el horizonte")
        top = max(points, key=lambda point: point.median)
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
        data = {"type": "flood_alert", "alertId": alert_id, "riverId": reach.river_id, "level": level}
        messages = topic_messages(
            message_for(reach, level, top),
            {zone: zone_message_for(reach, level, top, zone) for zone in zones_of(reach.sector_ids)},
            data,
        )
        return self._push_once(result, created, messages, now)

    def _push_once(
        self, result: ReachResult, created: bool, messages: list[PushMessage], now: datetime
    ) -> ReachResult:
        alert_id = result.alert_id or ""
        if not created and self._store.was_pushed(alert_id):
            result.status = "skipped"
            return result
        # Recién creada, o creada en una pasada anterior cuyo push falló: se (re)envía.
        result.status = "created" if created else "resent"
        # Si falla uno, la alerta no queda como enviada y la próxima pasada reenvía todos: un
        # tema puede recibirla dos veces, pero ninguno se queda sin ella.
        try:
            for topic, title, body, data in messages:
                self._messenger.send_to_topic(topic, title=title, body=body, data=data, channel=FLOOD_CHANNEL)
        except Exception as exc:  # la alerta ya quedó en Firestore y la app la ve igual
            logger.exception("No se pudo enviar el push de %s", alert_id)
            result.detail = f"{PUSH_FAILED}: {exc}"
            return result
        self._store.mark_pushed(alert_id, now)
        return result

    def _check_official(self, config: OfficialConfig, now: datetime, dry_run: bool) -> list[ReachResult]:
        """Una alerta por día de inicio con la mayor severidad que cubre algún sector."""
        assert self._official is not None
        strongest: dict[date, tuple[CapAlert, tuple[str, ...]]] = {}
        for alert in self._official.recent(now):
            if alert.status != "Actual" or alert.msg_type == "Cancel" or alert.expires <= now:
                continue
            if official_level(alert.severity) is None:
                continue
            sectors = tuple(
                point.sector_id
                for point in config.points
                if any(contains(polygon, point.lat, point.lon) for polygon in alert.polygons)
            )
            if not sectors:
                continue
            day = local_day(alert.onset)
            current = strongest.get(day)
            if current is None or SEVERITY_RANK[alert.severity] > SEVERITY_RANK[current[0].severity]:
                strongest[day] = (alert, sectors)
        return [
            self._official_result(alert, sectors, day, config, now, dry_run)
            for day, (alert, sectors) in sorted(strongest.items())
        ]

    def _official_result(
        self,
        alert: CapAlert,
        sectors: tuple[str, ...],
        day: date,
        config: OfficialConfig,
        now: datetime,
        dry_run: bool,
    ) -> ReachResult:
        level = official_level(alert.severity) or "watch"
        alert_id = f"{day:%Y%m%d}_{OFFICIAL_SOURCE}_{level}"
        result = ReachResult(
            OFFICIAL_SOURCE, "quiet", level=level, peak_at=alert.onset, alert_id=alert_id, detail=alert.severity
        )
        if level == "watch" and any(
            self._store.exists(f"{day - timedelta(days=back):%Y%m%d}_{OFFICIAL_SOURCE}_warning") for back in (0, 1)
        ):
            result.status, result.detail = "skipped", "ya hay una advertencia mayor para estos días"
            return result
        if dry_run:
            result.status = "would_create"
            return result
        notify = SEVERITY_RANK[alert.severity] >= SEVERITY_RANK[config.push_min_severity]
        created = self._store.create_once(
            alert_id,
            {
                "source": OFFICIAL_SOURCE,
                "official": True,
                "modelled": False,
                "issuer": alert.sender_name,
                "capId": alert.identifier,
                "sentAt": alert.sent,
                "label": official_label(alert),
                "event": alert.event,
                "severity": alert.severity,
                "level": level,
                "areaDesc": alert.area_desc,
                "instruction": alert.instruction,
                "url": alert.web,
                "sectorIds": list(sectors),
                "startsAt": alert.onset,
                "expiresAt": alert.expires,
                "createdAt": now,
                "notify": notify,
                "pushedAt": None,
            },
        )
        if not notify:
            result.status = "created" if created else "skipped"
            result.detail = f"{alert.severity}: se muestra en la app, sin push"
            return result
        data = {"type": "flood_alert", "alertId": alert_id, "source": OFFICIAL_SOURCE, "level": level}
        messages = topic_messages(
            official_message(alert, level),
            {zone: official_zone_message(alert, level, zone) for zone in zones_of(sectors)},
            data,
        )
        return self._push_once(result, created, messages, now)

    def _warning_near(self, reach: Reach, peak_day: date) -> bool:
        """Una `watch` no se avisa si hay `warning` para el mismo día de pico o el anterior:
        sonaría a que el riesgo bajó cuando la crecida mayor sigue vigente."""
        return any(
            self._store.exists(f"{(peak_day - timedelta(days=back)).strftime('%Y%m%d')}_{reach.id}_warning")
            for back in (0, 1)
        )
