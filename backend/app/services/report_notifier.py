"""Aviso por push al autor cuando la moderación cambia el estado de su reporte (ADR-0034).

El mensaje no lleva la descripción ni nada del reporte salvo su estado: puede verse en la
pantalla bloqueada. Llega al tema opaco de la cuenta (`push_topics.account_topic`).
"""

from __future__ import annotations

from app.schemas.reports import ReportStatus
from app.services.push import PushMessenger
from app.services.push_topics import account_topic

#: Cómo lo dice la app (`ReportStatus.label` en Dart).
STATUS_LABELS = {
    ReportStatus.IN_REVIEW: "En revisión",
    ReportStatus.APPROVED: "Aprobado",
    ReportStatus.RESOLVED: "Atendido",
    ReportStatus.REJECTED: "No publicado",
}


class PushReportNotifier:
    def __init__(self, messenger: PushMessenger, secret: str) -> None:
        self._messenger = messenger
        self._secret = secret

    def status_changed(self, *, uid: str, report_id: str, status: ReportStatus) -> None:
        topic = account_topic(uid, self._secret)
        label = STATUS_LABELS.get(status)
        if topic is None or label is None:
            return
        self._messenger.send_to_topic(
            topic,
            title="Tu reporte cambió de estado",
            body=f"Ahora está: {label}.",
            data={"type": "report_status", "reportId": report_id, "status": status.value},
        )
