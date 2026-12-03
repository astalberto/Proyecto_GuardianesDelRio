# reports — Reportes ciudadanos

**Dueño:** Cody · **Requerimientos:** RF-07 (reportes).

| Capa | Piezas |
|---|---|
| `domain/` | `Report`, `NewReport`, `ReportCategory`, `ReportStatus` (`Report.pending`: "Por enviar") · contrato `ReportRepository` · `CreateReportUseCase` (descripción opcional de hasta 500 caracteres), `WatchMyReportsUseCase`, `GetReportSectorsUseCase` |
| `data/` | **Modo local:** `LocalReportRepository` guarda en el teléfono con `shared_preferences`, por jugador; cada reporte queda en "Recibido" (ADR-0016) · **Modo servidor (ADR-0025):** `ApiReportRepository` guarda el reporte como pendiente con un ID generado por la app, lo envía con `ReportApiDataSource` (`POST /reports/new`) y lo reintenta sin conexión; "Mis reportes" junta `ReportFirestoreDataSource` (`reports where uid == yo`) con los pendientes |
| `presentation/` | `NewReportScreen` + `NewReportViewModel` (seguridad primero, categoría, sector, descripción, foto deshabilitada y casilla de seguridad) · `ReportConfirmationScreen`, `ReportsScreen` ("Mis reportes") y `ReportDetailScreen` con `ReportTimeline` |
| Composición | `reports_providers.dart` (ADR-0012) |

**Rutas:** `/mapa/reportes` · `/mapa/reportes/nuevo?sector=` · `/mapa/reportes/confirmacion?reporte=` · `/mapa/reportes/:reportId`.

**Privacidad:** la ubicación es el sector elegido, nunca el GPS; no hay foto: la firma de Cloudinary ya existe en el backend (ADR-0023), pero está apagada hasta que existan el consentimiento (D3) y la moderación; las reglas dejan leer a cada uno solo sus reportes; el formulario dice qué no se guarda (nombre, foto, ubicación).

**Moderación:** un admin cambia el estado desde `/perfil/admin/reportes` (`PATCH /admin/reports/{id}`, ADR-0030) y "Mis reportes" lo ve en vivo, sin código en esta feature.

**Siguiente:** la foto con Cloudinary y la capa de reportes aprobados en el mapa, sin `uid` (Sprint 6). Pendientes en [docs/TODOS.md](../../../../docs/TODOS.md).

Estado y pruebas: [docs/TRAZABILIDAD.md](../../../../docs/TRAZABILIDAD.md) §3.
