# water_quality — Eco-Datos y calidad del agua

**Dueño:** Cody · **Requerimientos:** RF-05.

| Capa | Piezas |
|---|---|
| `domain/` | `RiverEcoData`, `SectorFact`, `EcoStatus` (estable, atención, necesita cuidado) · `GetEcoDataUseCase`: indicadores derivados de los sectores del periódico (inundaciones, alcantarillado, deslaves, especies, agua tratada y lluvia récord) |
| `data/` | Ninguna propia: lee ríos y sectores con `RiverRepository` de `core/` |
| `presentation/` | `EcoDataScreen` + `EcoDataViewModel` (filtro por río, fuente y regla del estado visibles, aviso de seguridad) |
| Composición | `water_quality_providers.dart` (ADR-0012) |

**Rutas:** `/inicio/calidad-agua`.

**Regla del estado:** si la mitad o más de los sectores del río documentan contaminación, "Necesita cuidado"; si alguno la documenta, "Atención"; si no, "Estable". Son datos editoriales, no mediciones (ADR-0016), y la pantalla lo dice.

**Gotas XP (ADR-0027):** el río que está a la vista emite `content_viewed` con `refId` `eco-{riverId}` y `contentType` `eco_report`, por `EcoDataViewModel.viewed`, solo si ese río trae `ecoPriority: high`.

**Siguiente:** `GET /water-quality/{riverId}` en el backend con el proveedor de D5, y mostrar unidad, interpretación y fuente de cada medición.

Estado y pruebas: [docs/TRAZABILIDAD.md](../../../../docs/TRAZABILIDAD.md) §3.
