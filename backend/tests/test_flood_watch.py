"""Alertas de crecida con el pronóstico de GEOGLOWS (ADR-0031) y el caudal que se guarda
para la app (ADR-0039): cliente, servicio y seed."""

from __future__ import annotations

import json
from datetime import UTC, datetime, timedelta
from pathlib import Path
from typing import Any

import flood_check
import httpx
import pytest

from app.errors import ApiError
from app.services.flood_watch import (
    FLOOD_CHANNEL,
    FLOOD_TOPIC,
    PUSH_FAILED,
    TAP_HINT,
    FloodWatchService,
    parse_config,
    zones_of,
)
from app.services.hydrology import (
    FlowPoint,
    GeoglowsClient,
    ProviderError,
    parse_forecast,
)

DATA = Path(__file__).parent / "data"
SEED = Path(__file__).resolve().parents[2] / "firebase" / "seeds" / "app" / "flood_watch.json"
# 15:00 en Loja (UTC-5): el día local es el 3 de diciembre.
NOW = datetime(2026, 12, 3, 20, 0, tzinfo=UTC)


def real_sample() -> dict[str, Any]:
    return json.loads((DATA / "geoglows_forecast_620783441.json").read_text(encoding="utf-8"))


def reach(reach_id: str = "malacatos-centro", geoglows_id: int = 620783441, **overrides: Any) -> dict[str, Any]:
    data = {
        "id": reach_id,
        "riverId": "malacatos",
        "label": "río Malacatos (centro)",
        "geoglowsRiverId": geoglows_id,
        "sectorIds": ["A3", "B1"],
        "thresholds": {"watch": 20.0, "warning": 30.0},
    }
    data.update(overrides)
    return data


def config(*reaches: dict[str, Any], enabled: bool = True) -> dict[str, Any]:
    return {"enabled": enabled, "horizonHours": 72, "reaches": list(reaches) or [reach()]}


class FakeProvider:
    """Pronóstico con un pico fijo, o un error por tramo."""

    def __init__(self, peaks: dict[int, float | Exception]) -> None:
        self.peaks = peaks
        self.calls: list[int] = []

    def forecast(self, river_id: int) -> list[FlowPoint]:
        self.calls.append(river_id)
        value = self.peaks[river_id]
        if isinstance(value, Exception):
            raise value
        # El mismo pico cada día a las NOW + 6 h, para poder probar varios días seguidos.
        daily = [FlowPoint(NOW + timedelta(hours=6 + 24 * day), value, value + 2) for day in range(3)]
        return [
            FlowPoint(NOW - timedelta(hours=1), 1.0, 1.5),
            *daily,
            FlowPoint(NOW + timedelta(hours=9), 2.0, 3.0),
            # Fuera del horizonte de 72 h: nunca cuenta, aunque sea enorme.
            FlowPoint(NOW + timedelta(hours=100), 999.0, 999.0),
        ]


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


class MemoryFlowStore:
    """`riverFlows/` en memoria, o un Firestore que falla."""

    def __init__(self, fail: bool = False) -> None:
        self.docs: dict[str, dict[str, Any]] = {}
        self.fail = fail

    def save(self, reach_id: str, data: dict[str, Any]) -> None:
        if self.fail:
            raise RuntimeError("Firestore caído")
        self.docs[reach_id] = dict(data)


class SinglePeakProvider:
    """Un solo pico en un instante fijo, que se puede cambiar entre pasadas."""

    def __init__(self, at: datetime, flow: float) -> None:
        self.at, self.flow = at, flow

    def forecast(self, river_id: int) -> list[FlowPoint]:
        return [FlowPoint(self.at - timedelta(days=5), 1.0, 1.0), FlowPoint(self.at, self.flow, self.flow)]


class RecordingMessenger:
    """`sent` guarda los avisos de toda Loja (uno por alerta); `all`, también los de cada zona."""

    def __init__(self, fail: bool = False, fail_topic: str | None = None) -> None:
        self.sent: list[dict[str, Any]] = []
        self.all: list[dict[str, Any]] = []
        self.fail = fail
        self.fail_topic = fail_topic

    def send_to_topic(
        self, topic: str, *, title: str, body: str, data: dict[str, str], channel: str | None = None
    ) -> None:
        if self.fail or topic == self.fail_topic:
            raise RuntimeError("FCM caído")
        push = {"topic": topic, "title": title, "body": body, "data": data, "channel": channel}
        self.all.append(push)
        if topic == FLOOD_TOPIC:
            self.sent.append(push)


def service(
    peaks: dict[int, float | Exception], data: dict[str, Any] | None = None, *, fail_push: bool = False
) -> tuple[FloodWatchService, MemoryAlertStore, RecordingMessenger]:
    store = MemoryAlertStore(config() if data is None else data)
    messenger = RecordingMessenger(fail=fail_push)
    return FloodWatchService(FakeProvider(peaks), store, messenger), store, messenger


# --- Cliente de GEOGLOWS -------------------------------------------------------------


def test_parses_the_real_geoglows_response() -> None:
    points = parse_forecast(real_sample())
    assert len(points) == 6
    assert points[0] == FlowPoint(datetime(2026, 12, 3, 0, 0, tzinfo=UTC), 2.7, 2.7)
    assert points[2].upper == 1.7


def test_skips_empty_filler_values() -> None:
    payload = real_sample()
    payload["flow_median"][1] = ""
    assert len(parse_forecast(payload)) == 5


@pytest.mark.parametrize("bad", [-1.0, float("nan"), float("inf"), "3.2", True, 1e9])
def test_rejects_invalid_flows(bad: Any) -> None:
    payload = real_sample()
    payload["flow_median"][0] = bad
    with pytest.raises(ProviderError):
        parse_forecast(payload)


@pytest.mark.parametrize(
    "breaks",
    [
        lambda p: p.update(datetime=p["datetime"][:-1]),
        lambda p: p["datetime"].__setitem__(0, "ayer"),
        lambda p: p["datetime"].__setitem__(0, "2026-12-03T00:00:00"),
        lambda p: p["metadata"].__setitem__("units", {"short": "cfs"}),
        lambda p: p.pop("flow_median"),
        lambda p: p.update(flow_median=[""] * 6, flow_uncertainty_upper=[""] * 6),
    ],
)
def test_rejects_broken_responses(breaks: Any) -> None:
    payload = real_sample()
    breaks(payload)
    with pytest.raises(ProviderError):
        parse_forecast(payload)


def test_client_calls_the_forecast_endpoint_without_a_key() -> None:
    seen: list[httpx.Request] = []

    def handler(request: httpx.Request) -> httpx.Response:
        seen.append(request)
        return httpx.Response(200, json=real_sample())

    client = GeoglowsClient("https://geoglows.test/api/v2/", timeout_seconds=1, transport=httpx.MockTransport(handler))
    assert len(client.forecast(620783441)) == 6
    assert str(seen[0].url) == "https://geoglows.test/api/v2/forecast/620783441?format=json"
    assert "authorization" not in seen[0].headers


@pytest.mark.parametrize(
    "response",
    [httpx.Response(500), httpx.Response(200, text="<html>no es json</html>")],
)
def test_client_turns_http_problems_into_provider_errors(response: httpx.Response) -> None:
    client = GeoglowsClient(
        "https://geoglows.test/api/v2", timeout_seconds=1, transport=httpx.MockTransport(lambda _: response)
    )
    with pytest.raises(ProviderError):
        client.forecast(1)


# --- Servicio ------------------------------------------------------------------------


def test_below_the_watch_threshold_nothing_happens() -> None:
    svc, store, messenger = service({620783441: 12.0})
    summary = svc.check(NOW)
    assert [r.status for r in summary.results] == ["quiet"]
    assert summary.results[0].peak_flow == 12.0
    assert store.alerts == {} and messenger.sent == []


@pytest.mark.parametrize(("flow", "level"), [(20.0, "watch"), (29.9, "watch"), (30.0, "warning"), (45.0, "warning")])
def test_creates_the_alert_for_the_level_reached(flow: float, level: str) -> None:
    svc, store, messenger = service({620783441: flow})
    summary = svc.check(NOW)
    alert_id = f"20261203_malacatos-centro_{level}"
    assert summary.results[0].status == "created"
    assert list(store.alerts) == [alert_id]
    alert = store.alerts[alert_id]
    assert alert["level"] == level
    assert alert["peakFlow"] == flow
    assert alert["peakAt"] == NOW + timedelta(hours=6)
    assert alert["threshold"] == (30.0 if level == "warning" else 20.0)
    assert alert["source"] == "geoglows" and alert["modelled"] is True
    assert alert["expiresAt"] == NOW + timedelta(hours=18)
    assert alert["pushedAt"] == NOW
    assert len(messenger.sent) == 1
    push = messenger.sent[0]
    assert push["topic"] == FLOOD_TOPIC
    assert push["data"] == {"type": "flood_alert", "alertId": alert_id, "riverId": "malacatos", "level": level}
    assert "no una alerta oficial" in push["body"]


def test_each_touched_zone_gets_its_own_notice_on_the_high_importance_channel() -> None:
    svc, _, messenger = service({620783441: 40.0})  # el tramo cubre A3 (Sur) y B1 (Centro)
    svc.check(NOW)
    assert [p["topic"] for p in messenger.all] == [FLOOD_TOPIC, "flood-alerts-sur", "flood-alerts-centro"]
    south = messenger.all[1]
    assert south["title"] == "Río Malacatos (centro): alerta de crecida en tu zona (Sur)"
    assert south["data"]["zone"] == "sur" and "zone" not in messenger.all[0]["data"]
    assert all(p["channel"] == FLOOD_CHANNEL for p in messenger.all)
    assert all(p["body"].endswith(TAP_HINT) and "no una alerta oficial" in p["body"] for p in messenger.all)


def test_a_watch_notice_names_the_level_in_the_zone() -> None:
    svc, _, messenger = service({620783441: 22.0}, config(reach(sectorIds=["C2"])))
    svc.check(NOW)
    assert [p["topic"] for p in messenger.all] == [FLOOD_TOPIC, "flood-alerts-norte"]
    assert messenger.all[1]["title"] == "Río Malacatos (centro): vigilancia de crecida en tu zona (Norte)"


@pytest.mark.parametrize(
    ("flow", "title", "lead"),
    [
        (
            40.0,
            "Río Malacatos (centro): alerta de crecida",
            (
                "Peligro alto. El pronóstico llega a 40.0 m³/s el 3/12 a las 21:00, más que el nivel de "
                "alerta (30.0 m³/s). Aléjate de la orilla"
            ),
        ),
        (
            22.0,
            "Río Malacatos (centro): vigilancia de crecida",
            (
                "Peligro moderado. El pronóstico llega a 22.0 m³/s el 3/12 a las 21:00, más que el nivel "
                "de vigilancia (20.0 m³/s). Mantente lejos de la orilla"
            ),
        ),
    ],
)
def test_the_notice_says_which_river_how_dangerous_and_when(flow: float, title: str, lead: str) -> None:
    """ADR-0040: el río y el nivel en el título; el peligro, el pico y su hora de Loja al empezar."""
    svc, _, messenger = service({620783441: flow})
    svc.check(NOW)
    push = messenger.sent[0]
    assert push["title"] == title
    assert push["body"].startswith(lead)
    assert push["body"].endswith(TAP_HINT) and "no una alerta oficial" in push["body"]


def test_zones_come_from_the_sector_prefix_in_south_center_north_order() -> None:
    assert zones_of(["C1", "A2", "B3", "A4"]) == ["sur", "centro", "norte"]
    assert zones_of(["X9"]) == []


def test_alerts_carry_no_personal_data() -> None:
    svc, store, _ = service({620783441: 40.0})
    svc.check(NOW)
    (alert,) = store.alerts.values()
    assert set(alert) == {
        "reachId", "riverId", "label", "sectorIds", "level", "peakFlow", "peakAt",
        "threshold", "unit", "source", "modelled", "createdAt", "expiresAt", "pushedAt",
    }  # fmt: skip


def test_running_twice_the_same_day_neither_duplicates_nor_resends() -> None:
    svc, store, messenger = service({620783441: 40.0})
    svc.check(NOW)
    second = svc.check(NOW + timedelta(hours=3))
    assert second.results[0].status == "skipped"
    assert len(store.alerts) == 1 and len(messenger.sent) == 1


def test_a_new_local_day_can_alert_again() -> None:
    svc, store, messenger = service({620783441: 40.0})
    svc.check(NOW)
    svc.check(NOW + timedelta(days=1))
    assert sorted(store.alerts) == ["20261203_malacatos-centro_warning", "20261204_malacatos-centro_warning"]
    assert len(messenger.sent) == 2


def test_the_day_follows_ecuador_time_not_utc() -> None:
    svc, store, _ = service({620783441: 40.0})
    svc.check(datetime(2026, 12, 4, 3, 0, tzinfo=UTC))  # 22:00 del 3 en Loja
    assert list(store.alerts) == ["20261203_malacatos-centro_warning"]


def test_watch_escalates_to_warning_but_not_back() -> None:
    peaks: dict[int, float | Exception] = {620783441: 22.0}
    svc, store, messenger = service(peaks)
    svc.check(NOW)
    peaks[620783441] = 35.0
    svc.check(NOW + timedelta(hours=3))
    peaks[620783441] = 22.0
    third = svc.check(NOW + timedelta(hours=6))
    assert sorted(store.alerts) == ["20261203_malacatos-centro_warning", "20261203_malacatos-centro_watch"]
    assert [p["data"]["level"] for p in messenger.sent] == ["watch", "warning"]
    assert third.results[0].status == "skipped"


def test_a_zone_push_failing_midway_resends_every_topic_on_the_next_pass() -> None:
    svc, store, messenger = service({620783441: 40.0})  # Sur y Centro
    messenger.fail_topic = "flood-alerts-centro"
    first = svc.check(NOW)
    alert_id = "20261203_malacatos-centro_warning"
    assert (first.results[0].detail or "").startswith(PUSH_FAILED)
    assert store.alerts[alert_id]["pushedAt"] is None

    messenger.fail_topic = None
    messenger.all.clear()
    second = svc.check(NOW + timedelta(hours=3))
    assert second.results[0].status == "resent"
    assert [p["topic"] for p in messenger.all] == [FLOOD_TOPIC, "flood-alerts-sur", "flood-alerts-centro"]
    assert store.alerts[alert_id]["pushedAt"] == NOW + timedelta(hours=3)


def test_one_failing_reach_does_not_stop_the_others() -> None:
    data = config(reach(), reach("jipiro", 620593550, riverId="jipiro", label="río Jipiro"))
    svc, store, _ = service({620783441: ProviderError("timeout"), 620593550: 40.0}, data)
    summary = svc.check(NOW)
    assert [r.status for r in summary.results] == ["failed", "created"]
    assert list(store.alerts) == ["20261203_jipiro_warning"]


def test_a_failed_push_keeps_the_alert_and_is_retried_on_the_next_pass() -> None:
    svc, store, messenger = service({620783441: 40.0}, fail_push=True)
    first = svc.check(NOW)
    alert_id = "20261203_malacatos-centro_warning"
    assert first.results[0].status == "created"
    assert (first.results[0].detail or "").startswith(PUSH_FAILED)
    assert store.alerts[alert_id]["pushedAt"] is None

    messenger.fail = False
    second = svc.check(NOW + timedelta(hours=3))
    assert second.results[0].status == "resent"
    assert len(messenger.sent) == 1
    assert store.alerts[alert_id]["pushedAt"] == NOW + timedelta(hours=3)

    third = svc.check(NOW + timedelta(hours=6))
    assert third.results[0].status == "skipped"
    assert len(messenger.sent) == 1


def test_the_same_forecast_peak_seen_three_days_is_one_alert() -> None:
    peak_at = NOW + timedelta(hours=60)
    store = MemoryAlertStore(config())
    messenger = RecordingMessenger()
    svc = FloodWatchService(SinglePeakProvider(peak_at, 40.0), store, messenger)
    for day in range(3):
        svc.check(NOW + timedelta(days=day))
    assert list(store.alerts) == ["20261206_malacatos-centro_warning"]
    assert len(messenger.sent) == 1


def test_no_watch_right_after_a_warning_for_the_previous_day() -> None:
    provider = SinglePeakProvider(NOW + timedelta(hours=6), 40.0)
    store = MemoryAlertStore(config())
    messenger = RecordingMessenger()
    svc = FloodWatchService(provider, store, messenger)
    svc.check(NOW)
    provider.at, provider.flow = NOW + timedelta(days=1, hours=6), 22.0
    result = svc.check(NOW + timedelta(days=1)).results[0]
    assert result.status == "skipped"
    assert [p["data"]["level"] for p in messenger.sent] == ["warning"]


def test_dry_run_writes_and_sends_nothing() -> None:
    svc, store, messenger = service({620783441: 40.0})
    summary = svc.check(NOW, dry_run=True)
    assert summary.results[0].status == "would_create"
    assert store.alerts == {} and messenger.sent == []


@pytest.mark.parametrize("data", [config(enabled=False), {}])
def test_disabled_or_missing_config_does_nothing(data: dict[str, Any]) -> None:
    svc, store, messenger = service({620783441: 40.0}, data)
    if data == {}:
        store.data = None
    summary = svc.check(NOW)
    assert summary.enabled is False and summary.results == []
    assert messenger.sent == []


def test_a_broken_config_is_a_clear_server_error() -> None:
    svc, _, _ = service({620783441: 40.0}, config(reach(thresholds={"watch": 30.0, "warning": 20.0})))
    with pytest.raises(ApiError) as caught:
        svc.check(NOW)
    assert caught.value.code == "flood_config_invalid"


@pytest.mark.parametrize(
    ("broken", "fragment"),
    [
        (reach(id="con_guion_bajo"), "id"),
        (reach(geoglowsRiverId="620783441"), "geoglowsRiverId"),
        (reach(thresholds={"watch": 0, "warning": 5}), "watch"),
        (reach(sectorIds="A1"), "sectorIds"),
        (reach(label=""), "label"),
    ],
)
def test_parse_config_names_the_broken_field(broken: dict[str, Any], fragment: str) -> None:
    with pytest.raises(ValueError, match=fragment):
        parse_config(config(broken))


# --- Caudal para la app (ADR-0039) ---------------------------------------------------


def two_reaches() -> dict[str, Any]:
    return config(reach(), reach("jipiro", 620593550, riverId="jipiro", label="río Jipiro", sectorIds=["C1"]))


def test_saves_the_forecast_of_each_reach_without_asking_geoglows_again() -> None:
    provider = FakeProvider({620783441: 12.0, 620593550: 3.0})
    flows = MemoryFlowStore()
    service = FloodWatchService(provider, MemoryAlertStore(two_reaches()), RecordingMessenger(), flows=flows)
    summary = service.check(NOW)

    assert provider.calls == [620783441, 620593550]
    assert [r.flow_saved for r in summary.results] == [True, True]
    assert [(doc["reachId"], doc["order"]) for doc in flows.docs.values()] == [("malacatos-centro", 0), ("jipiro", 1)]
    doc = flows.docs["malacatos-centro"]
    # Desde el último punto que ya pasó hasta las 72 h: el de las 100 h queda fuera.
    assert doc["times"][0] == NOW - timedelta(hours=1)
    assert max(doc["times"]) == NOW + timedelta(hours=54)
    assert len(doc["times"]) == len(doc["flows"]) == 5
    assert max(doc["flows"]) == 12.0
    assert doc["thresholds"] == {"watch": 20.0, "warning": 30.0}
    assert doc["updatedAt"] == NOW


def test_the_saved_flow_says_it_is_modelled_and_carries_no_personal_data() -> None:
    flows = MemoryFlowStore()
    FloodWatchService(FakeProvider({620783441: 12.0}), MemoryAlertStore(config()), RecordingMessenger(), flows=flows).check(NOW)
    (doc,) = flows.docs.values()
    assert doc["source"] == "geoglows" and doc["modelled"] is True and doc["unit"] == "m3/s"
    assert set(doc) == {
        "reachId", "riverId", "label", "sectorIds", "order", "times", "flows",
        "thresholds", "unit", "source", "modelled", "updatedAt",
    }  # fmt: skip


def test_running_again_replaces_the_flow_instead_of_adding_documents() -> None:
    peaks: dict[int, float | Exception] = {620783441: 12.0}
    flows = MemoryFlowStore()
    service = FloodWatchService(FakeProvider(peaks), MemoryAlertStore(config()), RecordingMessenger(), flows=flows)
    service.check(NOW)
    peaks[620783441] = 15.0
    service.check(NOW + timedelta(hours=3))
    assert list(flows.docs) == ["malacatos-centro"]
    assert max(flows.docs["malacatos-centro"]["flows"]) == 15.0
    assert flows.docs["malacatos-centro"]["updatedAt"] == NOW + timedelta(hours=3)


def test_a_flow_that_cannot_be_saved_never_stops_the_alert() -> None:
    store, messenger = MemoryAlertStore(two_reaches()), RecordingMessenger()
    provider = FakeProvider({620783441: 40.0, 620593550: 40.0})
    summary = FloodWatchService(provider, store, messenger, flows=MemoryFlowStore(fail=True)).check(NOW)
    assert [(r.status, r.flow_saved) for r in summary.results] == [("created", False), ("created", False)]
    assert len(store.alerts) == 2 and len(messenger.sent) == 2


def test_a_reach_without_forecast_keeps_its_previous_flow() -> None:
    peaks: dict[int, float | Exception] = {620783441: 12.0}
    flows = MemoryFlowStore()
    service = FloodWatchService(FakeProvider(peaks), MemoryAlertStore(config()), RecordingMessenger(), flows=flows)
    service.check(NOW)
    peaks[620783441] = ProviderError("timeout")
    (result,) = service.check(NOW + timedelta(hours=3)).results
    assert (result.status, result.flow_saved) == ("failed", None)
    assert flows.docs["malacatos-centro"]["updatedAt"] == NOW


def test_dry_run_saves_no_flow() -> None:
    flows = MemoryFlowStore()
    service = FloodWatchService(
        FakeProvider({620783441: 12.0}), MemoryAlertStore(config()), RecordingMessenger(), flows=flows
    )
    (result,) = service.check(NOW, dry_run=True).results
    assert result.flow_saved is None and flows.docs == {}


@pytest.mark.parametrize(("fail", "code"), [(False, 0), (True, 1)])
def test_the_cron_turns_red_when_a_flow_is_not_saved(fail: bool, code: int, monkeypatch: pytest.MonkeyPatch) -> None:
    soon = SinglePeakProvider(datetime.now(UTC) + timedelta(hours=6), 12.0)
    service = FloodWatchService(
        soon, MemoryAlertStore(config()), RecordingMessenger(), flows=MemoryFlowStore(fail=fail)
    )
    monkeypatch.setattr("app.dependencies.get_flood_watch_service", lambda: service)
    monkeypatch.setenv("FIREBASE_PROJECT_ID", "demo-guardianes")
    monkeypatch.setattr("sys.argv", ["flood_check.py", "--project", "demo-guardianes"])
    assert flood_check.main() == code


def test_the_seed_config_is_valid_and_covers_the_flood_sectors() -> None:
    parsed = parse_config(json.loads(SEED.read_text(encoding="utf-8")))
    assert parsed.enabled
    covered = {sector for r in parsed.reaches for sector in r.sector_ids}
    overlay = json.loads((SEED.parent / "sector_overlay.json").read_text(encoding="utf-8"))
    flood = {sector_id for sector_id, sector in overlay.items() if "flood" in sector.get("topics", [])}
    assert flood <= covered, f"sectores con inundación sin tramo: {sorted(flood - covered)}"
