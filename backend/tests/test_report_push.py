"""El tema de FCM de cada cuenta y el aviso de cambio de estado (ADR-0034)."""

from __future__ import annotations

from typing import Any

from app.schemas.reports import ReportStatus
from app.services.push_topics import account_topic
from app.services.report_notifier import PushReportNotifier


class RecordingMessenger:
    def __init__(self) -> None:
        self.sent: list[dict[str, Any]] = []

    def send_to_topic(
        self, topic: str, *, title: str, body: str, data: dict[str, str], channel: str | None = None
    ) -> None:
        self.sent.append({"topic": topic, "title": title, "body": body, "data": data, "channel": channel})


def test_the_topic_is_stable_opaque_and_different_per_account() -> None:
    topic = account_topic("cuenta-1", "secreto")

    assert topic == account_topic("cuenta-1", "secreto")
    assert topic != account_topic("cuenta-2", "secreto")
    assert topic != account_topic("cuenta-1", "otro-secreto")
    assert topic is not None and topic.startswith("acct-") and len(topic) == 37
    assert "cuenta-1" not in topic


def test_without_a_secret_there_is_no_topic() -> None:
    assert account_topic("cuenta-1", "") is None


def test_the_notice_says_only_the_new_status() -> None:
    messenger = RecordingMessenger()

    PushReportNotifier(messenger, "secreto").status_changed(
        uid="cuenta-1", report_id="telefono_0001", status=ReportStatus.APPROVED
    )

    (sent,) = messenger.sent
    assert sent["topic"] == account_topic("cuenta-1", "secreto")
    assert (sent["title"], sent["body"]) == ("Tu reporte cambió de estado", "Ahora está: Aprobado.")
    assert sent["data"] == {"type": "report_status", "reportId": "telefono_0001", "status": "approved"}


def test_without_a_secret_nothing_is_sent() -> None:
    messenger = RecordingMessenger()

    PushReportNotifier(messenger, "").status_changed(
        uid="cuenta-1", report_id="telefono_0001", status=ReportStatus.REJECTED
    )

    assert messenger.sent == []
