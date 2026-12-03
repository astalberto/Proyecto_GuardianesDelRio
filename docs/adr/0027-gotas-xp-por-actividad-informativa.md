# ADR-0027: Gotas XP por actividad informativa

- **Estado:** Aceptada por el grupo (2026-11-23) como decisión de producto (D6). El esquema de eventos (API_CONTRACTS §3) se aprueba en el PR del código, como pide CLAUDE.md.
- **Contexto:**
  - Con el giro de ADR-0026 la app es, sobre todo, informativa y de reportes. Hoy las Gotas XP salen solo de lecciones, trivias, minijuegos y misiones, así que leer, que es lo principal, no da nada.
  - El motor del backend ya lleva una racha de días con actividad (`streak` en `points_engine.py`), y el ID determinista de los eventos admite un sufijo diario (`{uid}_{refId}_{type}[_{yyyymmdd}]`).
- **Decisión:**
  1. **Se mantiene la economía de Gotas XP.** Los valores y topes siguen siendo provisionales y viven en `config/gamification`: el backend los calcula y el cliente nunca envía puntos.
  2. **Dos eventos nuevos.** Los dos los emite solo un usuario con cuenta (ADR-0026).
     - **`daily_login`:** abrir la app con sesión, una vez al día. `refId` = `app` e ID `{uid}_app_daily_login_{yyyymmdd}`. Da los puntos del día y alimenta la racha que el motor ya lleva.
     - **`content_viewed`:** la primera vez que se consulta un contenido de alta prioridad. `refId` = ID del contenido, sin sufijo de día (una sola vez por contenido), y `contentType` ∈ `river_story` (historia de un río o sector), `eco_report` (informe ambiental de Eco-Datos) o `sensor_reading` (lectura de calidad del agua).
  3. **Qué contenido da puntos lo marca el contenido, no el código.** Los seeds llevan `priority: high`; el exportador y el validador lo aceptan, y la app solo emite `content_viewed` para lo marcado.
  4. **Siguen las fuentes de hoy:** lecciones, trivias, minijuegos (mientras D11 decide) y misiones.
  5. **Los dos motores coinciden.** `SimulatedProgressRepository` (modo local) calcula igual que el backend, y `firebase/seeds/app/progress_cases.json` suma casos de racha y de primera lectura.
- **Implementación (2026-12-03, rama `feature/gamification-gotas-informativas`, propuesta hasta aprobar el PR):**
  - **Valores provisionales:** `daily_login` 5 y `content_viewed` 10, en `firebase/seeds/app/gamification.json`.
  - **Marcas en el contenido:** `priority: high` en los 3 ríos de `app/rivers.json` y en los 13 sectores; el Eco-Datos de un río se marca con `ecoPriority: high` en ese río y su `refId` es `eco-{riverId}`, porque Eco-Datos no es un documento propio.
  - **Lista del backend:** `export_app_content.py` deriva de esas marcas `contentRewards` (`{refId: contentType}`) dentro de `config/gamification`, y valida que no haya dos contenidos con el mismo ID. `POST /events` solo acepta un `content_viewed` de esa lista con su `contentType`; si no, responde 422 `unknown_content`. Así el cliente no puede inventar contenidos para sumar Gotas XP.
  - **En la app:** `RecordDailyVisitUseCase` y `RecordContentViewUseCase` viven en `core/domain/usecases/`, porque los usan varias features (regla 4).
    - Inicio emite `daily_login` al abrirse. Las fichas de río y sector, y Eco-Datos con el río que está a la vista, emiten `content_viewed` solo para lo marcado.
    - Cada use case recuerda lo que ya envió en la ejecución, para no repetir peticiones.
    - Un invitado no envía nada: lo frena `ApiProgressEventRepository`.
    - Si el envío falla, la pantalla se muestra igual.
- **Alternativas consideradas:**
  - **Puntos por cada lectura, no solo la primera:** se abusa abriendo y cerrando la misma ficha.
  - **Medir el tiempo de lectura:** más justo, pero más complejo y fácil de falsear desde el cliente.
- **Consecuencias:**
  - Cambia el esquema de eventos (API_CONTRACTS §3).
  - Hacen falta pruebas de idempotencia: un segundo `daily_login` del mismo día y un segundo `content_viewed` del mismo contenido no suman.
  - El seed necesita marcar el contenido de alta prioridad: es trabajo de contenido de Cody (ríos y Eco-Datos).
  - Se implementa en el sprint de cierre del MVP (17 al 31 de diciembre).
