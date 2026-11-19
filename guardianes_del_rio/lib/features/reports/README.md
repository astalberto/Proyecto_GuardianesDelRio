# reports — Reportes ciudadanos

**Dueño:** Cody · **Requerimientos:** RF-07 (reportes).

| Capa | Piezas |
|---|---|
| `domain/` | `Report`, `NewReport`, `ReportCategory`, `ReportStatus` · contrato `ReportRepository` · `CreateReportUseCase` (descripción opcional de hasta 500 caracteres), `WatchMyReportsUseCase`, `GetReportSectorsUseCase` |
| `data/` | `LocalReportRepository`: guarda en el teléfono con `shared_preferences`, por jugador; cada reporte queda en "Recibido" (ADR-0016) |
| `presentation/` | `NewReportScreen` + `NewReportViewModel` (seguridad primero, categoría, sector, descripción, foto deshabilitada y casilla de seguridad) · `ReportConfirmationScreen`, `ReportsScreen` ("Mis reportes") y `ReportDetailScreen` con `ReportTimeline` |
| Composición | `reports_providers.dart` (ADR-0012) |

**Rutas:** `/mapa/reportes` · `/mapa/reportes/nuevo?sector=` · `/mapa/reportes/confirmacion?reporte=` · `/mapa/reportes/:reportId`.

**Privacidad:** la ubicación es el sector elegido, nunca el GPS; no hay foto: la firma de Cloudinary ya existe en el backend (ADR-0023), pero está apagada hasta que existan el consentimiento (D3), la moderación y `POST /reports`; el formulario dice qué no se guarda (nombre, foto, ubicación).

**Siguiente:** `POST /reports` con moderación (`PATCH /admin/reports/{id}`), la foto con Cloudinary y la capa de reportes aprobados en el mapa (Sprint 6).

Estado y pruebas: [docs/TRAZABILIDAD.md](../../../../docs/TRAZABILIDAD.md) §3.
