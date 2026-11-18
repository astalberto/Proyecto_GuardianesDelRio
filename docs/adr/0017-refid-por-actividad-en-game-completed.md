# ADR-0017: `refId` por actividad en `game_completed`

- **Estado:** Propuesta (2026-11-18), pendiente de aprobación de los tres porque cambia el esquema de eventos (API_CONTRACTS.md §3 y regla 5 de CLAUDE.md).
- **Contexto:** cada documento de juego del periódico (`games/A5`, `B4`, `C7`) trae varias actividades. Con el ID `{uid}_{gameId}_game_completed_{yyyymmdd}`, terminar la sopa de letras de A5 y después su laberinto produce el mismo ID: el segundo evento se descarta por idempotencia y no puntúa. La unidad real de juego es la actividad.
- **Decisión:**
  1. `game_completed` pasa a registrarse por actividad. No se crea un tipo de evento nuevo, para no multiplicar tipos antes de tener uno funcionando.
  2. `refId` es `{gameId}-{activityId}`. Los `id` de actividad del seed ya tienen esa forma (`A5-wordsearch`), así que el `refId` es ese mismo `id`, sin repetir el prefijo.
  3. El ID queda `{uid}_{gameId}-{activityId}_game_completed_{yyyymmdd}` y sigue siendo diario.
  4. En la app, `ProgressEvent.gameActivityCompleted` arma el evento y `ProgressEvent.create` rechaza un `game_completed` sin actividad.
- **Consecuencias:**
  - Dos actividades del mismo juego ya no chocan: cada una puntúa como máximo una vez al día.
  - Con 14 actividades, D6 tiene que fijar topes diarios (TODOS.md, "Topes anti-farming").
  - El backend debe comprobar que el `refId` corresponde a una actividad de `games/{gameId}`. Por eso los IDs de juego no pueden contener `-`.
  - Ningún minijuego emite todavía este evento, así que el cambio no invalida datos ya guardados.
