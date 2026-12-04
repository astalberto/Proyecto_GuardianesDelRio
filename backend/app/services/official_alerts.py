"""Advertencias oficiales del INAMHI en formato CAP 1.2 (ADR-0032).

El INAMHI publica sus advertencias meteorológicas como mensajes CAP (Common Alerting
Protocol, OASIS 1.2) en un feed RSS registrado en la OMM, de dominio público:
`https://cap-sources.s3.amazonaws.com/ec-inamhi-es/rss.xml`. Cada advertencia sale como
varios mensajes, uno por severidad (Moderate, Severe o Extreme), cada uno con el
polígono de su zona.

El feed y cada mensaje son entrada no confiable (SECURITY.md §8):
- no se aceptan DTD ni entidades, para evitar XXE y la expansión de entidades;
- hay un tope de tamaño;
- solo se siguen los enlaces que están en la misma carpeta del feed;
- se validan fechas con zona horaria, la severidad, las coordenadas y el largo de los textos.

Un mensaje inválido se salta. Si el feed falla entero, se lanza `ProviderError`.
"""

from __future__ import annotations

import logging
import math
import re
import xml.etree.ElementTree as ET
from dataclasses import dataclass
from datetime import datetime, timedelta
from email.utils import parsedate_to_datetime
from typing import Protocol

import httpx

from app.services.hydrology import ProviderError

logger = logging.getLogger("guardianes.official_alerts")

CAP_NS = {"cap": "urn:oasis:names:tc:emergency:cap:1.2"}
#: Orden de las severidades de CAP. `Unknown` no está: un mensaje así se salta.
SEVERITY_RANK = {"Minor": 0, "Moderate": 1, "Severe": 2, "Extreme": 3}
MSG_TYPES = ("Alert", "Update", "Cancel")
#: El feed pesa ~25 KB y cada mensaje ~6 KB: más de esto es un error o un abuso.
MAX_DOCUMENT_BYTES = 512 * 1024
#: Un mensaje publicado hace más de esto ya venció (las advertencias duran ~3 días).
MAX_ITEM_AGE = timedelta(days=7)
MAX_ITEMS = 30
_MAX_TEXT = 2000
_MAX_HEADLINE = 160
_IDENTIFIER = re.compile(r"^[\w.:\-]{1,200}$")


@dataclass(frozen=True)
class CapAlert:
    identifier: str
    sender_name: str
    sent: datetime
    status: str
    msg_type: str
    event: str
    headline: str
    severity: str
    onset: datetime
    expires: datetime
    instruction: str
    area_desc: str
    web: str | None
    #: Cada polígono es una lista de (lat, lon), cerrada como manda CAP.
    polygons: tuple[tuple[tuple[float, float], ...], ...]


class OfficialAlertProvider(Protocol):
    def recent(self, now: datetime) -> list[CapAlert]: ...


def _parse_xml(content: bytes, what: str) -> ET.Element:
    if len(content) > MAX_DOCUMENT_BYTES:
        raise ProviderError(f"{what} pesa demasiado ({len(content)} bytes)")
    head = content[:4096].upper()
    if b"<!DOCTYPE" in head or b"<!ENTITY" in content.upper():
        raise ProviderError(f"{what} trae DTD o entidades: no se procesa")
    try:
        return ET.fromstring(content)
    except ET.ParseError as exc:
        raise ProviderError(f"{what} no es XML válido: {exc}") from exc


def _instant(value: str | None, field: str) -> datetime:
    if not value:
        raise ProviderError(f"falta {field}")
    try:
        parsed = datetime.fromisoformat(value.strip())
    except ValueError as exc:
        raise ProviderError(f"{field} inválida: {value!r}") from exc
    if parsed.tzinfo is None:
        raise ProviderError(f"{field} sin zona horaria: {value!r}")
    return parsed


def _line(element: ET.Element, path: str) -> str:
    """Un texto corto en una sola línea (titular, evento, zona)."""
    value = element.findtext(path, default="", namespaces=CAP_NS) or ""
    return " ".join(value.split())[:_MAX_HEADLINE]


def _block(element: ET.Element, path: str) -> str:
    """Un texto largo que conserva sus saltos de línea (las instrucciones)."""
    return (element.findtext(path, default="", namespaces=CAP_NS) or "").strip()[:_MAX_TEXT]


def parse_polygon(raw: str) -> tuple[tuple[float, float], ...]:
    """`"lat,lon lat,lon ..."` de CAP. Al menos 4 puntos (el primero se repite al final)."""
    points: list[tuple[float, float]] = []
    for pair in raw.split():
        try:
            lat_text, lon_text = pair.split(",")
            lat, lon = float(lat_text), float(lon_text)
        except ValueError as exc:
            raise ProviderError(f"punto de polígono inválido: {pair!r}") from exc
        if not (math.isfinite(lat) and math.isfinite(lon) and -90 <= lat <= 90 and -180 <= lon <= 180):
            raise ProviderError(f"coordenada fuera de rango: {pair!r}")
        points.append((lat, lon))
    if len(points) < 4:
        raise ProviderError("un polígono necesita al menos 4 puntos")
    return tuple(points)


def contains(polygon: tuple[tuple[float, float], ...], lat: float, lon: float) -> bool:
    """Si el punto cae dentro del polígono (rayo par-impar; sirve a la escala de un país)."""
    inside = False
    for (lat1, lon1), (lat2, lon2) in zip(polygon, polygon[1:] + polygon[:1], strict=True):
        if (lat1 > lat) != (lat2 > lat) and lon < (lon2 - lon1) * (lat - lat1) / (lat2 - lat1) + lon1:
            inside = not inside
    return inside


def parse_cap(content: bytes) -> CapAlert:
    """Un mensaje CAP 1.2 validado. Lanza `ProviderError` si no se puede usar."""
    root = _parse_xml(content, "el mensaje CAP")
    if root.tag != f"{{{CAP_NS['cap']}}}alert":
        raise ProviderError("no es un mensaje CAP 1.2")
    identifier = (root.findtext("cap:identifier", default="", namespaces=CAP_NS) or "").strip()
    if not _IDENTIFIER.match(identifier):
        raise ProviderError(f"identificador inválido: {identifier!r}")
    status = root.findtext("cap:status", default="", namespaces=CAP_NS)
    msg_type = root.findtext("cap:msgType", default="", namespaces=CAP_NS)
    if msg_type not in MSG_TYPES:
        raise ProviderError(f"msgType inesperado: {msg_type!r}")
    info = root.find("cap:info", CAP_NS)
    if info is None:
        raise ProviderError("el mensaje no trae info")
    severity = info.findtext("cap:severity", default="", namespaces=CAP_NS)
    if severity not in SEVERITY_RANK:
        raise ProviderError(f"severidad inesperada: {severity!r}")
    sent = _instant(root.findtext("cap:sent", namespaces=CAP_NS), "sent")
    onset = _instant(
        info.findtext("cap:onset", namespaces=CAP_NS) or info.findtext("cap:effective", namespaces=CAP_NS)
        or root.findtext("cap:sent", namespaces=CAP_NS),
        "onset",
    )
    expires = _instant(info.findtext("cap:expires", namespaces=CAP_NS), "expires")
    if expires <= onset:
        raise ProviderError("expires no es posterior a onset")
    web = (info.findtext("cap:web", default="", namespaces=CAP_NS) or "").strip()
    polygons = tuple(
        parse_polygon(element.text or "") for element in info.iterfind("cap:area/cap:polygon", CAP_NS)
    )
    headline = _line(info, "cap:headline")
    event = _line(info, "cap:event")
    if not headline and not event:
        raise ProviderError("el mensaje no dice qué evento es")
    return CapAlert(
        identifier=identifier,
        sender_name=_line(info, "cap:senderName") or "INAMHI",
        sent=sent,
        status=status,
        msg_type=msg_type,
        event=event,
        headline=headline or event,
        severity=severity,
        onset=onset,
        expires=expires,
        instruction=_block(info, "cap:instruction"),
        area_desc=_line(info, "cap:area/cap:areaDesc"),
        web=web if web.startswith("https://") and len(web) <= 300 else None,
        polygons=polygons,
    )


def parse_rss(content: bytes, *, allowed_prefix: str, now: datetime) -> list[str]:
    """Los enlaces de los mensajes recientes del feed, solo los de la carpeta permitida."""
    root = _parse_xml(content, "el feed")
    links: list[str] = []
    for item in root.iter("item"):
        link = (item.findtext("link") or "").strip()
        if not link.startswith(allowed_prefix) or not link.endswith(".xml") or ".." in link:
            logger.warning("Enlace del feed fuera de la carpeta permitida: %r", link[:200])
            continue
        published = item.findtext("pubDate")
        if published:
            try:
                if now - parsedate_to_datetime(published) > MAX_ITEM_AGE:
                    continue
            except (TypeError, ValueError):
                pass  # sin fecha legible: se revisa el mensaje, que trae la suya
        links.append(link)
        if len(links) >= MAX_ITEMS:
            break
    return links


class InamhiCapClient:
    """Lee el feed CAP del INAMHI. Sin clave ni cabeceras propias, con timeout."""

    def __init__(self, feed_url: str, *, timeout_seconds: float, transport: httpx.BaseTransport | None = None) -> None:
        if not feed_url.startswith("https://"):
            raise ValueError("el feed CAP tiene que ser https")
        self._feed_url = feed_url
        self._prefix = feed_url.rsplit("/", 1)[0] + "/"
        self._timeout = timeout_seconds
        self._transport = transport

    def recent(self, now: datetime) -> list[CapAlert]:
        try:
            with httpx.Client(timeout=self._timeout, transport=self._transport, follow_redirects=False) as client:
                links = parse_rss(self._get(client, self._feed_url), allowed_prefix=self._prefix, now=now)
                alerts: list[CapAlert] = []
                for link in links:
                    try:
                        alerts.append(parse_cap(self._get(client, link)))
                    except (ProviderError, httpx.HTTPError) as exc:
                        logger.warning("Mensaje CAP saltado (%s): %s", link, exc)
                return alerts
        except httpx.HTTPError as exc:
            raise ProviderError(f"el feed del INAMHI no respondió bien: {exc}") from exc

    @staticmethod
    def _get(client: httpx.Client, url: str) -> bytes:
        response = client.get(url)
        response.raise_for_status()
        return response.content
