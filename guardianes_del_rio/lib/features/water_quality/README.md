# water_quality — Eco-Datos: caudal estimado y calidad del agua

**Dueño:** Cody · **Requerimientos:** RF-05 · **Decisiones:** ADR-0016 (datos del periódico), ADR-0037 (el estado del río vive aquí) y ADR-0039 (caudal estimado, propuesta).

| Capa | Piezas |
|---|---|
| `domain/` | **Caudal:** `ReachForecast` (el pronóstico de un tramo), `ReachFlow` (de ahora a 3 días: máximo, nivel, tendencia y si está atrasado), el contrato `RiverFlowRepository` y `WatchRiverFlowsUseCase` · **Periódico:** `RiverEcoData`, `SectorFact`, `EcoStatus` (estable, atención, necesita cuidado) y `GetEcoDataUseCase`: indicadores derivados de los sectores (inundaciones, alcantarillado, deslaves, especies, agua tratada y lluvia récord) |
| `data/` | **Modo servidor:** `FirestoreRiverFlowRepository` y `RiverFlowFirestoreDataSource` leen `riverFlows/` · **Modo local:** `GeoglowsRiverFlowRepository` y `GeoglowsDataSource` piden a GEOGLOWS los tramos de `assets/content/flow_reaches.json` · Los ríos y los sectores salen del `RiverRepository` de `core/` |
| `presentation/` | `EcoDataScreen`, con `EcoDataViewModel` y `RiverFlowsViewModel`. Arriba, las alertas de los últimos 7 días con "Qué hacer" (`FloodAlertsBlock` de `core/`). Después, del río elegido: el caudal (`RiverFlowBlock` y `FlowChart`, con los textos en `flow_texts.dart`), quién lo mide con sensores (`SensorsBlock`) y lo que documenta el periódico, con cada dato enlazado a su sector |
| Composición | `water_quality_providers.dart` (ADR-0012): elige de dónde sale el caudal según el modo |

**Rutas:** `/inicio/calidad-agua` · `/inicio/calidad-agua?rio=` (desde "Estado de este río" en la ficha del río).

**Reglas del caudal (ADR-0039):**
- Lo calcula un modelo, no un sensor: siempre lleva "Estimado", su fuente y cuándo se consultó. Nunca dice "en vivo".
- Con más de 12 horas sin consultarse avisa que está atrasado. Un pronóstico que ya se acabó no se muestra.
- Usa los mismos tramos, horizonte, mediana y umbrales que las alertas. Si cambias uno, cambia `firebase/seeds/app/flood_watch.json` y corre `export_app_content.py`.

**Regla del estado del periódico:** si la mitad o más de los sectores del río documentan contaminación, "Necesita cuidado"; si alguno la documenta, "Atención"; si no, "Estable". Son datos editoriales, no mediciones (ADR-0016), y la pantalla lo dice.

**Gotas XP (ADR-0027):** el río que está a la vista emite `content_viewed` con `refId` `eco-{riverId}` y `contentType` `eco_report`, por `EcoDataViewModel.viewed`, solo si ese río trae `ecoPriority: high`.

**Siguiente (D5):**
- las lecturas de los sensores de HydroMet, si la UNL da acceso: un DataSource nuevo y la misma pantalla (TODOS);
- la calidad del agua (pH, turbidez): `GET /water-quality/{riverId}` en el backend con el proveedor que se elija, mostrando la unidad, la interpretación y la fuente de cada medición.

Estado y pruebas: [docs/TRAZABILIDAD.md](../../../../docs/TRAZABILIDAD.md) §3.
