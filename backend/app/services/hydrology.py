"""Pronóstico de caudal de GEOGLOWS ECMWF (ADR-0031). Es caudal **modelado**, no son sensores.

`GET {base}/forecast/{river_id}?format=json` no pide clave y responde, cada 3 horas y
con 15 días por delante, `datetime`, `flow_median`, `flow_uncertainty_lower` y
`flow_uncertainty_upper` en m³/s (`metadata.units.short == "cms"`). Datos con licencia
CC BY 4.0: la app muestra la atribución.

La respuesta es entrada no confiable (SECURITY.md §8): se validan fechas, números y
unidades, y cualquier cosa rara se convierte en `ProviderError` en vez de en una alerta.
"""

from __future__ import annotations

import math
from dataclasses import dataclass
from datetime import datetime
from typing import Any, Protocol

import httpx

#: Un caudal por encima de esto en los ríos de Loja es un dato roto, no una crecida.
MAX_PLAUSIBLE_FLOW = 100_000.0


class ProviderError(Exception):
    """El proveedor no respondió, tardó demasiado o mandó datos que no se pueden usar."""


@dataclass(frozen=True)
class FlowPoint:
    at: datetime
    median: float
    upper: float


class StreamflowProvider(Protocol):
    def forecast(self, river_id: int) -> list[FlowPoint]: ...


def _flow(value: Any) -> float | None:
    """`None` para el relleno (`""` o null); `ProviderError` para un número inválido."""
    if value is None or value == "":
        return None
    if isinstance(value, bool) or not isinstance(value, int | float):
        raise ProviderError(f"caudal que no es un número: {value!r}")
    number = float(value)
    if not math.isfinite(number) or number < 0 or number > MAX_PLAUSIBLE_FLOW:
        raise ProviderError(f"caudal fuera de rango: {value!r}")
    return number


def _instant(value: Any) -> datetime:
    if not isinstance(value, str):
        raise ProviderError(f"fecha que no es texto: {value!r}")
    try:
        parsed = datetime.fromisoformat(value)
    except ValueError as exc:
        raise ProviderError(f"fecha inválida: {value!r}") from exc
    if parsed.tzinfo is None:
        raise ProviderError(f"fecha sin zona horaria: {value!r}")
    return parsed


def parse_forecast(payload: Any) -> list[FlowPoint]:
    """Convierte la respuesta JSON de `forecast` en puntos validados, en orden."""
    if not isinstance(payload, dict):
        raise ProviderError("la respuesta no es un objeto JSON")
    units = (payload.get("metadata") or {}).get("units") or {}
    if units and units.get("short") != "cms":
        raise ProviderError(f"unidades inesperadas: {units!r}")
    dates = payload.get("datetime")
    medians = payload.get("flow_median")
    uppers = payload.get("flow_uncertainty_upper") or medians
    if not isinstance(dates, list) or not isinstance(medians, list) or not isinstance(uppers, list):
        raise ProviderError("faltan las series datetime o flow_median")
    if not (len(dates) == len(medians) == len(uppers)):
        raise ProviderError("las series no tienen el mismo largo")

    points: list[FlowPoint] = []
    for raw_at, raw_median, raw_upper in zip(dates, medians, uppers, strict=True):
        median = _flow(raw_median)
        if median is None:
            continue
        upper = _flow(raw_upper)
        points.append(FlowPoint(at=_instant(raw_at), median=median, upper=max(upper or median, median)))
    if not points:
        raise ProviderError("el pronóstico no trae ningún caudal")
    return sorted(points, key=lambda point: point.at)


class GeoglowsClient:
    """Cliente HTTP de GEOGLOWS con timeout. Sin clave ni cabeceras propias."""

    def __init__(self, base_url: str, *, timeout_seconds: float, transport: httpx.BaseTransport | None = None) -> None:
        self._base_url = base_url.rstrip("/")
        self._timeout = timeout_seconds
        self._transport = transport

    def forecast(self, river_id: int) -> list[FlowPoint]:
        url = f"{self._base_url}/forecast/{int(river_id)}"
        try:
            with httpx.Client(timeout=self._timeout, transport=self._transport) as client:
                response = client.get(url, params={"format": "json"})
                response.raise_for_status()
                payload = response.json()
        except httpx.HTTPError as exc:
            raise ProviderError(f"GEOGLOWS no respondió bien para {river_id}: {exc}") from exc
        except ValueError as exc:
            raise ProviderError(f"GEOGLOWS mandó algo que no es JSON para {river_id}") from exc
        return parse_forecast(payload)
