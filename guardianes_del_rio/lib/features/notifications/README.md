# notifications — Notificaciones

**Dueño:** Alberto · **Requerimientos:** RF-10 (notificaciones) · **Decisiones:** [ADR-0031](../../../../docs/adr/0031-alertas-de-crecida-con-el-pronostico-de-geoglows.md) (pronóstico de GEOGLOWS) y [ADR-0032](../../../../docs/adr/0032-advertencias-oficiales-del-inamhi-en-cap.md) (advertencias oficiales del INAMHI).

Las alertas de crecida, con el aviso honesto (`SafetyDisclaimer`) y "Qué hacer" en cada alerta activa, y el aviso de cambio de estado de un reporte (ADR-0034): `reportPushSyncProvider` suscribe la cuenta a su tema opaco (`pushTopic` de `POST /me`) y la desuscribe al cerrar sesión. Faltan los recordatorios y el aviso con la app abierta (`onMessage`).

| Capa | Piezas |
|---|---|
| `domain/` | `FloodAlert` con `FloodAlertSource` (`forecast` u `official`), `FloodLevel` (pronóstico: `watch` = 2 años, `warning` = 5 años; oficial: Moderate y Severe/Extreme), `FloodAlertSettings`, `AlertSubscriptionResult` · contratos `FloodAlertRepository` y `AlertSubscriptionRepository` · `WatchRecentFloodAlertsUseCase` (últimos 7 días, la más nueva primero, con los nombres de los sectores), `GetFloodAlertSettingsUseCase`, `SetFloodAlertsEnabledUseCase` |
| `data/` | `FloodAlertFirestoreDataSource` (`alerts/` por `createdAt`, sin índice compuesto) · `FcmTopicDataSource` (permiso y tema `flood-alerts`) · `FirestoreFloodAlertRepository`, `FcmAlertSubscriptionRepository` (recuerda en el teléfono si se activó) y los sustitutos sin Firebase |
| `presentation/` | `FloodAlertsScreen` + `FloodAlertsViewModel` y `RecentFloodAlertsViewModel` |
| Composición | `notifications_providers.dart` (ADR-0012) |

**Ruta:** `/perfil/alertas`, con acceso desde Perfil para todos, también para un invitado.

**Privacidad:** el push va a un tema de FCM, así que nadie guarda el token del teléfono. Las alertas no llevan datos personales.

**Seguridad:** la pantalla empieza por qué hacer si el río crece. Cada tarjeta dice su origen: «Oficial · INAMHI» (advertencia del INAMHI) o «Pronóstico» (caudal de un modelo, GEOGLOWS, no sensores ni una alerta oficial). Remite a la Secretaría de Gestión de Riesgos y al ECU 911.

**Sin Firebase** (web de desarrollo, pruebas): no hay push y la lista queda vacía.

Estado y pruebas: [docs/TRAZABILIDAD.md](../../../../docs/TRAZABILIDAD.md) §3.
