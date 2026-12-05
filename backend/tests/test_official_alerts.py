"""Advertencias oficiales del INAMHI en CAP (ADR-0032): parser, cliente, servicio y seed.

Los mensajes de `tests/data/inamhi_*.xml` son reales, del feed del 2026-12-01, sin la
firma XML (no se verifica, ADR-0032): la advertencia "LLUVIAS Y TORMENTAS ELÉCTRICAS",
con un mensaje por severidad. El Severe
y el Moderate cubren la ciudad de Loja; el Extreme es el de Galápagos.
"""

from __future__ import annotations

import json
from dataclasses import replace
from datetime import UTC, datetime, timedelta
from pathlib import Path
from typing import Any

import httpx
import pytest

from app.errors import ApiError
from app.services.flood_watch import (
    FLOOD_TOPIC,
    PUSH_FAILED,
    FloodWatchService,
    parse_config,
)
from app.services.hydrology import FlowPoint, ProviderError
from app.services.official_alerts import (
    MAX_DOCUMENT_BYTES,
    CapAlert,
    InamhiCapClient,
    contains,
    parse_cap,
    parse_rss,
)

DATA = Path(__file__).parent / "data"
SEED = Path(__file__).resolve().parents[2] / "firebase" / "seeds" / "app" / "flood_watch.json"
FEED = "https://cap-sources.s3.amazonaws.com/ec-inamhi-es/rss.xml"
PREFIX = "https://cap-sources.s3.amazonaws.com/ec-inamhi-es/"
# 2026-12-03 15:00 en Loja: la advertencia (del 1 a las 19:00 al 4 a las 19:00) está vigente.
NOW = datetime(2026, 12, 3, 20, 0, tzinfo=UTC)
LOJA = (-3.99, -79.204)  # La Tebaida y la Puerta de la Ciudad quedan a menos de 3 km


def sample(name: str) -> bytes:
    return (DATA / f"inamhi_{name}.xml").read_bytes()


def official_config(**overrides: Any) -> dict[str, Any]:
    official = {
        "enabled": True,
        "pushMinSeverity": "Severe",
        "points": [
            {"sectorId": "A3", "lat": -4.01829, "lon": -79.20297},
            {"sectorId": "B2", "lat": -3.98955, "lon": -79.20414},
        ],
    }
    official.update(overrides)
    return {
        "enabled": True,
        "horizonHours": 72,
        "reaches": [
            {
                "id": "malacatos-centro",
                "riverId": "malacatos",
                "label": "río Malacatos (centro)",
                "geoglowsRiverId": 620783441,
                "sectorIds": ["A3"],
                "thresholds": {"watch": 20.0, "warning": 30.0},
            }
        ],
        "official": official,
    }


class QuietProvider:
    """GEOGLOWS sin crecida: así cada prueba mira solo las advertencias oficiales."""

    def __init__(self) -> None:
        self.calls = 0

    def forecast(self, river_id: int) -> list[FlowPoint]:
        self.calls += 1
        return [FlowPoint(NOW + timedelta(hours=3), 1.0, 1.5)]


class FakeOfficial:
    def __init__(self, alerts: list[CapAlert] | Exception) -> None:
        self.alerts = alerts
        self.calls = 0

    def recent(self, now: datetime) -> list[CapAlert]:
        self.calls += 1
        if isinstance(self.alerts, Exception):
            raise self.alerts
        return list(self.alerts)


class MemoryAlertStore:
    def __init__(self, data: dict[str, Any] | None) -> None:
        self.data = data
        self.alerts: dict[str, dict[str, Any]] = {}

    def get_config(self) -> dict[str, Any] | None:
        return self.data

    def exists(self, alert_id: str) -> bool:
        return alert_id in self.alerts

    def create_once(self, alert_id: str, data: dict[str, Any]) -> bool:
        if alert_id in self.alerts:
            return False
        self.alerts[alert_id] = dict(data)
        return True

    def was_pushed(self, alert_id: str) -> bool:
        return self.alerts.get(alert_id, {}).get("pushedAt") is not None

    def mark_pushed(self, alert_id: str, at: datetime) -> None:
        self.alerts[alert_id]["pushedAt"] = at


class RecordingMessenger:
    """`sent` guarda los avisos de toda Loja (uno por alerta); `all`, también los de cada zona."""

    def __init__(self, fail: bool = False) -> None:
        self.sent: list[dict[str, Any]] = []
        self.all: list[dict[str, Any]] = []
        self.fail = fail

    def send_to_topic(
        self, topic: str, *, title: str, body: str, data: dict[str, str], channel: str | None = None
    ) -> None:
        if self.fail:
            raise RuntimeError("FCM caído")
        push = {"topic": topic, "title": title, "body": body, "data": data, "channel": channel}
        self.all.append(push)
        if topic == FLOOD_TOPIC:
            self.sent.append(push)


def service(
    alerts: list[CapAlert] | Exception, data: dict[str, Any] | None = None, *, fail_push: bool = False
) -> tuple[FloodWatchService, MemoryAlertStore, RecordingMessenger, FakeOfficial]:
    store = MemoryAlertStore(official_config() if data is None else data)
    messenger = RecordingMessenger(fail=fail_push)
    official = FakeOfficial(alerts)
    return FloodWatchService(QuietProvider(), store, messenger, official), store, messenger, official


def official_results(summary: Any) -> list[Any]:
    return [result for result in summary.results if result.reach_id == "inamhi"]


# --- Parser ---------------------------------------------------------------------------


def test_parse_cap_reads_the_real_severe_message() -> None:
    alert = parse_cap(sample("cap_severe"))
    assert alert.identifier == "urn:oid:2.49.0.1.218.0.2026.12.1.20.15.29"
    assert (alert.status, alert.msg_type, alert.severity) == ("Actual", "Alert", "Severe")
    assert alert.headline == "LLUVIAS Y TORMENTAS ELÉCTRICAS"
    assert alert.sender_name == "INAMHI"
    assert alert.onset == datetime(2026, 12, 2, 0, 0, tzinfo=UTC)
    assert alert.expires == datetime(2026, 12, 5, 0, 0, tzinfo=UTC)
    assert alert.web == "https://www.inamhi.gob.ec/pronostico/advertencia.pdf"
    assert alert.area_desc == "Litoral, Sierra, Amazonía"
    assert "Loja" in alert.instruction
    assert any(contains(polygon, *LOJA) for polygon in alert.polygons)


def test_the_galapagos_polygon_does_not_cover_loja() -> None:
    alert = parse_cap(sample("cap_extreme"))
    assert alert.severity == "Extreme"
    assert not any(contains(polygon, *LOJA) for polygon in alert.polygons)


@pytest.mark.parametrize(
    ("old", "new", "message"),
    [
        (b"<cap:severity>Severe</cap:severity>", b"<cap:severity>Unknown</cap:severity>", "severidad"),
        (b"2026-12-04T19:00:00-05:00", b"2026-12-04T19:00:00", "zona horaria"),
        (b"<cap:msgType>Alert</cap:msgType>", b"<cap:msgType>Ack</cap:msgType>", "msgType"),
        (b"<cap:polygon>", b"<cap:polygon>95.0,-79.2 ", "fuera de rango"),
        (b"2026-12-04T19:00:00-05:00", b"2026-12-01T18:00:00-05:00", "posterior"),
    ],
)
def test_parse_cap_rejects_bad_fields(old: bytes, new: bytes, message: str) -> None:
    with pytest.raises(ProviderError, match=message):
        parse_cap(sample("cap_severe").replace(old, new, 1))


def test_parse_cap_rejects_dtds_and_entities() -> None:
    evil = (
        b'<?xml version="1.0"?><!DOCTYPE a [<!ENTITY x SYSTEM "file:///etc/passwd">]>'
        b'<cap:alert xmlns:cap="urn:oasis:names:tc:emergency:cap:1.2">&x;</cap:alert>'
    )
    with pytest.raises(ProviderError, match="DTD"):
        parse_cap(evil)


def test_parse_cap_rejects_huge_documents() -> None:
    with pytest.raises(ProviderError, match="pesa demasiado"):
        parse_cap(b"<a>" + b" " * MAX_DOCUMENT_BYTES + b"</a>")


def test_parse_cap_rejects_a_web_link_that_is_not_https() -> None:
    alert = parse_cap(sample("cap_severe").replace(b"https://www.inamhi.gob.ec", b"http://www.inamhi.gob.ec"))
    assert alert.web is None


def test_parse_rss_keeps_recent_links_of_the_same_folder() -> None:
    links = parse_rss(sample("rss"), allowed_prefix=PREFIX, now=NOW)
    # Los 26 mensajes van del 17 de noviembre al 1 de diciembre: a 7 días quedan los 6 del 1.
    assert len(links) == 6
    assert all(link.startswith(f"{PREFIX}2026-12-01-") and link.endswith(".xml") for link in links)
    assert f"{PREFIX}2026-12-01-20-15-29.xml" in links


def test_parse_rss_skips_links_outside_the_feed_folder() -> None:
    rss = sample("rss").replace(
        b"https://cap-sources.s3.amazonaws.com/ec-inamhi-es/2026-12-01-20-15-29.xml", b"https://evil.example/x.xml"
    )
    links = parse_rss(rss, allowed_prefix=PREFIX, now=NOW)
    assert "https://evil.example/x.xml" not in links


def test_parse_rss_drops_items_older_than_a_week() -> None:
    later = NOW + timedelta(days=30)
    assert parse_rss(sample("rss"), allowed_prefix=PREFIX, now=later) == []


# --- Cliente ---------------------------------------------------------------------------


def transport(routes: dict[str, httpx.Response]) -> tuple[httpx.MockTransport, list[str]]:
    seen: list[str] = []

    def handler(request: httpx.Request) -> httpx.Response:
        seen.append(str(request.url))
        return routes.get(str(request.url), httpx.Response(404))

    return httpx.MockTransport(handler), seen


def test_client_reads_the_feed_and_skips_broken_messages() -> None:
    routes = {
        FEED: httpx.Response(200, content=sample("rss")),
        f"{PREFIX}2026-12-01-20-15-29.xml": httpx.Response(200, content=sample("cap_severe")),
        f"{PREFIX}2026-12-01-20-13-49.xml": httpx.Response(200, content=b"<roto"),
    }
    mock, seen = transport(routes)
    alerts = InamhiCapClient(FEED, timeout_seconds=1, transport=mock).recent(NOW)
    assert [alert.severity for alert in alerts] == ["Severe"]  # el roto y los 404 se saltan
    assert all(url.startswith(PREFIX) for url in seen)


def test_client_raises_provider_error_when_the_feed_fails() -> None:
    mock, _ = transport({FEED: httpx.Response(503)})
    with pytest.raises(ProviderError, match="INAMHI"):
        InamhiCapClient(FEED, timeout_seconds=1, transport=mock).recent(NOW)


def test_client_requires_https() -> None:
    with pytest.raises(ValueError, match="https"):
        InamhiCapClient("http://cap-sources.s3.amazonaws.com/x/rss.xml", timeout_seconds=1)


# --- Servicio --------------------------------------------------------------------------


def test_a_severe_advisory_over_loja_creates_one_warning_and_one_push() -> None:
    svc, store, messenger, _ = service([parse_cap(sample("cap_severe"))])
    summary = svc.check(NOW)
    [result] = official_results(summary)
    assert (result.status, result.level, result.alert_id) == ("created", "warning", "20261201_inamhi_warning")
    doc = store.alerts["20261201_inamhi_warning"]
    assert doc["source"] == "inamhi" and doc["official"] is True and doc["modelled"] is False
    assert doc["label"] == "Lluvias y tormentas eléctricas"
    assert doc["severity"] == "Severe" and doc["sectorIds"] == ["A3", "B2"]
    assert doc["expiresAt"] == datetime(2026, 12, 5, 0, 0, tzinfo=UTC)
    assert doc["notify"] is True and doc["pushedAt"] == NOW
    # Sin datos personales (regla 7): solo lo que publicó el INAMHI y lo que calculamos.
    assert not {"uid", "email", "name", "token"} & set(doc)
    [push] = messenger.sent
    assert push["topic"] == FLOOD_TOPIC
    assert push["title"] == "Advertencia del INAMHI: lluvias y tormentas eléctricas"
    assert "hasta el 4/12 a las 19:00" in push["body"] and "911" in push["body"]
    assert push["data"] == {
        "type": "flood_alert",
        "alertId": "20261201_inamhi_warning",
        "source": "inamhi",
        "level": "warning",
    }
    # Y uno por zona tocada (A3 Sur, B2 Centro), dicho para la zona (ADR-0036).
    assert [p["topic"] for p in messenger.all] == [FLOOD_TOPIC, "flood-alerts-sur", "flood-alerts-centro"]
    assert messenger.all[2]["title"] == "Lluvias fuertes en tu zona (Centro)"
    assert "Advertencia del INAMHI hasta el 4/12 a las 19:00" in messenger.all[2]["body"]
    assert messenger.all[2]["data"]["zone"] == "centro"
    assert all(p["channel"] == "flood_alerts" for p in messenger.all)


def test_repeating_the_check_does_not_duplicate_or_resend() -> None:
    svc, store, messenger, _ = service([parse_cap(sample("cap_severe"))])
    svc.check(NOW)
    [again] = official_results(svc.check(NOW + timedelta(hours=3)))
    assert again.status == "skipped"
    assert len(store.alerts) == 1 and len(messenger.sent) == 1


def test_of_several_messages_of_one_advisory_only_the_strongest_over_loja_counts() -> None:
    alerts = [parse_cap(sample(name)) for name in ("cap_moderate", "cap_extreme", "cap_severe")]
    svc, store, messenger, _ = service(alerts)
    [result] = official_results(svc.check(NOW))
    # El Extreme es de Galápagos: en Loja manda el Severe, y el Moderate no crea nada.
    assert result.level == "warning" and store.alerts[result.alert_id]["severity"] == "Severe"
    assert list(store.alerts) == ["20261201_inamhi_warning"] and len(messenger.sent) == 1


def test_a_moderate_advisory_is_shown_but_does_not_ring() -> None:
    svc, store, messenger, _ = service([parse_cap(sample("cap_moderate"))])
    [result] = official_results(svc.check(NOW))
    assert (result.status, result.level) == ("created", "watch")
    assert store.alerts["20261201_inamhi_watch"]["notify"] is False
    assert messenger.sent == []
    [again] = official_results(svc.check(NOW))
    assert again.status == "skipped"


def test_a_moderate_after_a_warning_of_the_same_days_is_skipped() -> None:
    svc, store, _, official = service([parse_cap(sample("cap_severe"))])
    svc.check(NOW)
    official.alerts = [parse_cap(sample("cap_moderate"))]
    [result] = official_results(svc.check(NOW))
    assert result.status == "skipped" and "20261201_inamhi_watch" not in store.alerts


def test_push_min_severity_moderate_also_rings_for_moderate() -> None:
    svc, _, messenger, _ = service([parse_cap(sample("cap_moderate"))], official_config(pushMinSeverity="Moderate"))
    svc.check(NOW)
    assert len(messenger.sent) == 1


@pytest.mark.parametrize(
    "change",
    [
        {"status": "Exercise"},
        {"msg_type": "Cancel"},
        {"severity": "Minor"},
        {"expires": NOW - timedelta(minutes=1), "onset": NOW - timedelta(days=2)},
    ],
)
def test_ignored_messages_create_nothing(change: dict[str, Any]) -> None:
    alert = replace(parse_cap(sample("cap_severe")), **change)
    svc, store, messenger, _ = service([alert])
    assert official_results(svc.check(NOW)) == []
    assert store.alerts == {} and messenger.sent == []


def test_an_advisory_that_does_not_cover_any_sector_creates_nothing() -> None:
    svc, store, _, _ = service([parse_cap(sample("cap_extreme"))])
    assert official_results(svc.check(NOW)) == []
    assert store.alerts == {}


def test_a_failed_push_is_retried_on_the_next_check() -> None:
    svc, store, _, _ = service([parse_cap(sample("cap_severe"))], fail_push=True)
    [first] = official_results(svc.check(NOW))
    assert first.status == "created" and (first.detail or "").startswith(PUSH_FAILED)
    assert store.alerts[first.alert_id]["pushedAt"] is None
    messenger = RecordingMessenger()
    retry = FloodWatchService(QuietProvider(), store, messenger, FakeOfficial([parse_cap(sample("cap_severe"))]))
    [second] = official_results(retry.check(NOW + timedelta(hours=3)))
    assert second.status == "resent" and len(messenger.sent) == 1
    assert store.alerts[first.alert_id]["pushedAt"] == NOW + timedelta(hours=3)


def test_a_feed_failure_is_reported_and_does_not_stop_the_reaches() -> None:
    svc, _, _, _ = service(ProviderError("feed caído"))
    summary = svc.check(NOW)
    assert [result.reach_id for result in summary.results] == ["malacatos-centro", "inamhi"]
    assert summary.results[1].status == "failed" and summary.count("failed") == 1


def test_dry_run_creates_nothing() -> None:
    svc, store, messenger, _ = service([parse_cap(sample("cap_severe"))])
    [result] = official_results(svc.check(NOW, dry_run=True))
    assert result.status == "would_create" and store.alerts == {} and messenger.sent == []


@pytest.mark.parametrize("official", [None, {"enabled": False}])
def test_without_the_official_section_the_feed_is_not_read(official: dict[str, Any] | None) -> None:
    data = official_config()
    if official is None:
        del data["official"]
    else:
        data["official"].update(official)
    svc, _, _, provider = service([parse_cap(sample("cap_severe"))], data)
    assert official_results(svc.check(NOW)) == [] and provider.calls == 0


@pytest.mark.parametrize(
    ("override", "message"),
    [
        ({"pushMinSeverity": "Fuerte"}, "pushMinSeverity"),
        ({"points": []}, "points"),
        ({"points": [{"sectorId": "A3", "lat": -95.0, "lon": -79.2}]}, "lat"),
        ({"points": [{"lat": -4.0, "lon": -79.2}]}, "sectorId"),
    ],
)
def test_invalid_official_config_is_a_500(override: dict[str, Any], message: str) -> None:
    with pytest.raises(ValueError, match=message):
        parse_config(official_config(**override))
    svc, _, _, _ = service([], official_config(**override))
    with pytest.raises(ApiError) as caught:
        svc.check(NOW)
    assert caught.value.code == "flood_config_invalid"


# --- Seed ------------------------------------------------------------------------------


def test_seed_official_points_are_the_anchors_of_the_flood_sectors() -> None:
    seed = json.loads(SEED.read_text(encoding="utf-8"))
    overlay = json.loads((SEED.parent / "sector_overlay.json").read_text(encoding="utf-8"))
    config = parse_config(seed)
    assert config.official is not None and config.official.enabled
    assert config.official.push_min_severity == "Severe"
    reach_sectors = {sector for reach in config.reaches for sector in reach.sector_ids}
    assert {point.sector_id for point in config.official.points} == reach_sectors
    for point in config.official.points:
        lon, lat = overlay[point.sector_id]["anchor"]
        assert (point.lat, point.lon) == (lat, lon)


def test_the_real_severe_message_covers_the_seed_sectors() -> None:
    config = parse_config(json.loads(SEED.read_text(encoding="utf-8")))
    assert config.official is not None
    alert = parse_cap(sample("cap_severe"))
    covered = [p.sector_id for p in config.official.points if any(contains(g, p.lat, p.lon) for g in alert.polygons)]
    assert covered  # la advertencia del 1 de diciembre cubría Loja
