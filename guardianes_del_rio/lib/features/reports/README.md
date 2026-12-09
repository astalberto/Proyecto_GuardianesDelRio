# reports — Reportes ciudadanos

**Dueño:** Cody · **Requerimientos:** RF-07 (reportes).

| Capa | Piezas |
|---|---|
| `domain/` | `Report`, `NewReport`, `ReportCategory`, `ReportStatus` (`Report.pending`: "Por enviar") · contrato `ReportRepository` · `CreateReportUseCase` (descripción opcional de hasta 500 caracteres), `WatchMyReportsUseCase`, `GetReportSectorsUseCase` |
| `data/` | **Modo local:** `LocalReportRepository` guarda en el teléfono con `ReportLocalSource` (`shared_preferences`, una lista JSON por jugador); cada reporte queda en "Recibido" (ADR-0016) · **Modo servidor (ADR-0025):** `ApiReportRepository` guarda el reporte como pendiente con un ID generado por la app, lo envía con `ReportApiDataSource` (`POST /reports/new`) y lo reintenta sin conexión; "Mis reportes" junta `ReportFirestoreDataSource` (`reports where uid == yo`) con los pendientes · *(ADR-0023)* `PhotoPickerDataSource` (`image_picker`, copia en el teléfono) y `CloudinaryUploadDataSource` (sube con la firma de `POST /reports/upload-signature` antes de `POST /reports/new`); con las fotos apagadas en el servidor, el reporte va sin foto · *(ADR-0034)* el historial de estados con fechas |
| `presentation/` | `NewReportScreen` + `NewReportViewModel` (seguridad primero, categoría, sector, descripción, foto obligatoria salvo en «Mal olor» y casilla de seguridad) · `ReportConfirmationScreen`, `ReportsScreen` (el centro "Reportar": "Nuevo reporte", "Mis reportes" y la nota de moderación) y `ReportDetailScreen` con `ReportTimeline` · *(ADR-0037)* `MyReportsSummaryCard` y `MyReportsProfileSection`, que el router pone en Inicio y en Perfil (ranuras) |
| Composición | `reports_providers.dart` (ADR-0012) |

**Rutas (ADR-0037, botón central de la barra):** `/reportes` · `/reportes/nuevo?sector=` · `/reportes/confirmacion?reporte=` · `/reportes/:reportId`.

**Lista en pausa:** Riverpod pausa la lista del centro mientras el formulario está encima; `LocalReportRepository` usa un `StreamController` que guarda los cambios de esa pausa, para que la confirmación encuentre el reporte recién enviado.

**Privacidad:** la ubicación es el sector elegido, nunca el GPS; la foto solo la ve la moderación y nunca se publica; la copia del teléfono se borra al enviar, y en Cloudinary se borra con el reporte y con la cuenta (ADR-0023); las reglas dejan leer a cada uno solo sus reportes; el formulario dice qué no se guarda (nombre, foto, ubicación).

**Moderación:** un admin cambia el estado desde `/perfil/admin/reportes` (`PATCH /admin/reports/{id}`, ADR-0030) y "Mis reportes" lo ve en vivo, sin código en esta feature.

**Siguiente:** encender la foto en `dev` (secret y *upload preset* de Cloudinary). La capa de aprobados vive en `features/map` (ADR-0035). Pendientes en [docs/TODOS.md](../../../../docs/TODOS.md).

Estado y pruebas: [docs/TRAZABILIDAD.md](../../../../docs/TRAZABILIDAD.md) §3.
