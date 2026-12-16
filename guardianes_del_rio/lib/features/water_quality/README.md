# water_quality — Eco-Datos: caudal estimado y calidad del agua

**Dueño:** Cody · **Requerimientos:** RF-05 · **Decisiones:** ADR-0016 (datos del periódico), ADR-0037 (el estado del río vive aquí), ADR-0039 (caudal estimado, propuesta) ADR-0040 (un río por tarjeta, propuesta) y ADR-0041 (los ríos hoy en Inicio, propuesta).

| Capa | Piezas |
|---|---|
| `domain/` | **Caudal:** `WatchRiverFlowsUseCase` (pone a cada tramo el nombre de sus sectores), `WatchRiversTodayUseCase` (cada río con su resumen, para Inicio: `RiverToday`) y `RiverFlowOverview` (el tramo que más preocupa de cada río y el orden del detalle). `ReachForecast`, `ReachFlow` y el contrato `RiverFlowRepository` viven en `core/` desde ADR-0040, porque los usan las alertas · **Periódico:** `RiverEcoData`, `SectorFact`, `EcoStatus` (estable, atención, necesita cuidado) y `GetEcoDataUseCase`: indicadores derivados de los sectores (inundaciones, alcantarillado, deslaves, especies, agua tratada y lluvia récord) |
| `data/` | No tiene: el caudal sale de `core/data/flows/` (`riverFlows/` en el modo servidor, GEOGLOWS en el local) y los ríos y los sectores, del `RiverRepository` de `core/` |
| `presentation/` | `EcoDataScreen`, con `EcoDataViewModel` y `RiverFlowsViewModel`. Primero, un río por tarjeta (`RiverCarousel`: foto, caudal de ahora y peligro; se desliza o se toca para elegir el río). Debajo, los tramos del río elegido, del que más preocupa al que menos (`RiverFlowBlock`, con la escala `DangerScale` y el gráfico `FlowChart` en "Ver los próximos 3 días"; los textos, en `flow_texts.dart`). Después, las alertas de los últimos 7 días con "Qué hacer" (`FloodAlertsBlock` de `core/`), que suben arriba de todo si hay una vigente o si no cargan (ADR-0041). Al final, quién mide el río con sensores con sensores (`SensorsBlock`) y lo que documenta el periódico, con cada dato enlazado a su sector · `RiversTodayCard` + `RiversTodayViewModel`: "Los ríos hoy" de Inicio, que el router pone en la ranura `riversToday` de `HomeScreen`; no usa `EcoDataViewModel`, que registra la visita a Eco-Datos |
| Composición | `water_quality_providers.dart` (ADR-0012): los casos de uso, con el `riverFlowRepositoryProvider` de `core/`, que elige de dónde sale el caudal según el modo |

**Rutas:** `/inicio/calidad-agua` · `/inicio/calidad-agua?rio=` (desde "Estado de este río" en la ficha del río y desde cada fila de "Los ríos hoy" en Inicio).

**Reglas del caudal (ADR-0039):**
- Lo calcula un modelo, no un sensor: siempre lleva "Estimado", su fuente y cuándo se consultó. Nunca dice "en vivo".
- Con más de 12 horas sin consultarse avisa que está atrasado. Un pronóstico que ya se acabó no se muestra.
- Usa los mismos tramos, horizonte, mediana y umbrales que las alertas. Si cambias uno, cambia `firebase/seeds/app/flood_watch.json` y corre `export_app_content.py`.
- El peligro se dice en palabras (ADR-0040): vigilancia es "peligro moderado" y alerta, "peligro alto" (`floodDanger`, en `core/widgets/flood_alert_widgets.dart`). El push del backend usa las mismas.
- La tarjeta de cada río muestra el tramo que más preocupa (el de mayor nivel y, a igual nivel, el más cerca de su umbral de vigilancia), y el detalle empieza por ese mismo tramo.

**Regla del estado del periódico:** si la mitad o más de los sectores del río documentan contaminación, "Necesita cuidado"; si alguno la documenta, "Atención"; si no, "Estable". Son datos editoriales, no mediciones (ADR-0016), y la pantalla lo dice.

**Gotas XP (ADR-0027):** el río que está a la vista emite `content_viewed` con `refId` `eco-{riverId}` y `contentType` `eco_report`, por `EcoDataViewModel.viewed`, solo si ese río trae `ecoPriority: high`.

**Siguiente (D5):**
- las lecturas de los sensores de HydroMet, si la UNL da acceso: un DataSource nuevo y la misma pantalla (TODOS);
- la calidad del agua (pH, turbidez): `GET /water-quality/{riverId}` en el backend con el proveedor que se elija, mostrando la unidad, la interpretación y la fuente de cada medición.

Estado y pruebas: [docs/TRAZABILIDAD.md](../../../../docs/TRAZABILIDAD.md) §3.
