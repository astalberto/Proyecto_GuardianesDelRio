# notifications — Notificaciones

**Dueño:** Alberto · **Requerimientos:** RF-10 (notificaciones) · **Decisiones:** [ADR-0031](../../../../docs/adr/0031-alertas-de-crecida-con-el-pronostico-de-geoglows.md) (pronóstico de GEOGLOWS) y [ADR-0032](../../../../docs/adr/0032-advertencias-oficiales-del-inamhi-en-cap.md) (advertencias oficiales del INAMHI) · [ADR-0037](../../../../docs/adr/0037-reorganizacion-de-la-informacion-de-la-app.md) (reorganización: las alertas pasan a `core/`, temas por zona).

Los avisos push. Las alertas de crecida en sí (entidad, repositorio, `WatchRecentFloodAlertsUseCase` y sus widgets) viven en `core/` desde ADR-0037, y Eco-Datos las muestra con "Qué hacer". Aquí quedan la suscripción a los avisos de crecida, con la zona elegida; el aviso de cambio de estado de un reporte (ADR-0034), donde `reportPushSyncProvider` suscribe la cuenta a su tema opaco (`pushTopic` de `POST /me`) y la desuscribe al cerrar sesión; y lo que llega con la app abierta o se toca en la bandeja. Faltan los recordatorios.

| Capa | Piezas |
|---|---|
| `domain/` | `FloodAlertSettings` (activado y zona), `AlertSubscriptionResult`, `IncomingPush` con `PushKind` · contratos `AlertSubscriptionRepository`, `IncomingPushRepository` y `ReportPushRepository` · `GetFloodAlertSettingsUseCase`, `SetFloodAlertsEnabledUseCase`, `SetFloodAlertZoneUseCase`, `WatchForegroundPushUseCase`, `WatchOpenedPushUseCase`, `SyncReportPushUseCase` |
| `data/` | `FcmTopicDataSource` (permiso y temas `flood-alerts` o `flood-alerts-{sur,centro,norte}`) · `FcmMessageDataSource` (`onMessage` y el aviso tocado) · `PushPreferencesSource` (lo que el teléfono recuerda en `shared_preferences`: si se activaron los avisos, la zona y el tema de la cuenta) · `FcmAlertSubscriptionRepository` (al cambiar la zona se suscribe al tema nuevo antes de dejar el viejo), `FcmIncomingPushRepository`, `FcmReportPushRepository` y los sustitutos sin Firebase |
| `presentation/` | `FloodNoticesScreen` + `FloodAlertsViewModel` (activar y elegir la zona) · `ForegroundPushListener` con `ForegroundPushViewModel` y `OpenedPushViewModel`: con la app abierta muestra el aviso abajo con "Ver qué hacer" o "Ver mis reportes" |
| Composición | `notifications_providers.dart` (ADR-0012) |

**Ruta:** `/perfil/cuenta/avisos`, desde "Cuenta y privacidad", para todos, también para un invitado.

**Android:** el canal `flood_alerts`, de importancia alta, lo crea `MainActivity`; el backend lo pide con `channel_id` y pone el `alertId` como `tag`, para que un reenvío reemplace al aviso de la bandeja. Falta probarlo en un teléfono. iOS sigue sin push (APNs).

**Privacidad:** el push va a un tema de FCM, así que nadie guarda el token del teléfono. La zona la elige la persona y no se usa su ubicación. El backend no la guarda; FCM sabe a qué tema está suscrito el token del teléfono, sin `uid` ni cuenta. Las alertas no llevan datos personales.

**Seguridad:** la pantalla empieza por qué hacer si el río crece. Cada tarjeta dice su origen: «Oficial · INAMHI» (advertencia del INAMHI) o «Pronóstico» (caudal de un modelo, GEOGLOWS, no sensores ni una alerta oficial). Remite a la Secretaría de Gestión de Riesgos y al ECU 911.

**Qué dice el push de crecida (ADR-0040):** el título lleva el río y el nivel ("Río Malacatos (centro): alerta de crecida", con "en tu zona (Centro)" en el aviso por zona). El texto empieza por qué tan peligroso es ("Peligro alto" o "Peligro moderado"), con el caudal del pico, su día y su hora en Ecuador y el umbral que pasa. Lo arma `message_for` en `backend/app/services/flood_watch.py`; la app usa las mismas palabras.

**Sin Firebase** (web de desarrollo, pruebas): no hay push ni avisos con la app abierta. En el modo local, sin backend, no hay push: la crecida pronosticada se ve como aviso en Inicio, en el mapa y en Eco-Datos, solo con la app abierta (ADR-0040).

Estado y pruebas: [docs/TRAZABILIDAD.md](../../../../docs/TRAZABILIDAD.md) §3.
