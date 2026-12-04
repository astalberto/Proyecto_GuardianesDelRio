# notifications — Notificaciones

**Dueño:** Alberto · **Requerimientos:** RF-10 (notificaciones) · **Decisión:** [ADR-0031](../../../../docs/adr/0031-alertas-de-crecida-con-el-pronostico-de-geoglows.md).

Por ahora, solo las alertas de crecida. Faltan los recordatorios y el aviso de cambio de estado de un reporte (Sprint 8).

| Capa | Piezas |
|---|---|
| `domain/` | `FloodAlert`, `FloodLevel` (`watch` = 2 años, `warning` = 5 años), `FloodAlertSettings`, `AlertSubscriptionResult` · contratos `FloodAlertRepository` y `AlertSubscriptionRepository` · `WatchRecentFloodAlertsUseCase` (últimos 7 días, la más nueva primero, con los nombres de los sectores), `GetFloodAlertSettingsUseCase`, `SetFloodAlertsEnabledUseCase` |
| `data/` | `FloodAlertFirestoreDataSource` (`alerts/` por `createdAt`, sin índice compuesto) · `FcmTopicDataSource` (permiso y tema `flood-alerts`) · `FirestoreFloodAlertRepository`, `FcmAlertSubscriptionRepository` (recuerda en el teléfono si se activó) y los sustitutos sin Firebase |
| `presentation/` | `FloodAlertsScreen` + `FloodAlertsViewModel` y `RecentFloodAlertsViewModel` |
| Composición | `notifications_providers.dart` (ADR-0012) |

**Ruta:** `/perfil/alertas`, con acceso desde Perfil para todos, también para un invitado.

**Privacidad:** el push va a un tema de FCM, así que nadie guarda el token del teléfono. Las alertas no llevan datos personales.

**Seguridad:** la pantalla empieza por qué hacer si el río crece. Siempre dice que es un pronóstico de un modelo (GEOGLOWS), no sensores ni una alerta oficial, y remite al ECU 911.

**Sin Firebase** (web de desarrollo, pruebas): no hay push y la lista queda vacía.

Estado y pruebas: [docs/TRAZABILIDAD.md](../../../../docs/TRAZABILIDAD.md) §3.
