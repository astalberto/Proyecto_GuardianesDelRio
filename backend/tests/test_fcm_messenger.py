"""La notificación de Android de cada aviso (ADR-0031 y ADR-0037)."""

from app.repositories.fcm_messenger import android_notification


def test_an_alert_carries_its_id_as_tag_so_a_resend_replaces_it() -> None:
    notification = android_notification({"type": "flood_alert", "alertId": "a1"}, "flood_alerts")
    assert notification is not None
    assert notification.tag == "a1"
    assert notification.channel_id == "flood_alerts"


def test_a_report_notice_uses_the_default_channel_without_tag() -> None:
    assert android_notification({"type": "report_status"}, None) is None
