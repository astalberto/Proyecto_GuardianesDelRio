# games — Zona de juegos y minijuegos

**Dueño:** Josué · **Historias:** F3.1 (minijuegos); lista también las trivias de F2.4 · **Requerimientos:** RF-06.

| Capa | Piezas |
|---|---|
| `domain/` | `Game` (la página de una zona o la propia de la app), `GameActivity`, `GameActivityType`, `GameDifficulty` y `GameConfig` (`TriviaConfig`, `WordSearchConfig`, `CrosswordConfig`, `ChoiceRoundsConfig`, `MatchConfig`, `MazeConfig`, `RiverCleanerConfig`) · la partida de cada mecánica en `*_play.dart`, sin Flutter (regla 2) · contrato `GameRepository` · `GetGamesUseCase`, `GetGameActivityUseCase` y `CompleteGameActivityUseCase` (`game_completed` por actividad, sin puntaje) |
| `data/` | `GameRepositoryImpl` y `game_mappers.dart`: leen `assets/content/games.json`, generado desde `firebase/seeds/games.json`, `app/game_overlay.json` y `app/app_games.json` |
| `presentation/` | `GamesHubScreen` + `GamesHubViewModel` (métricas, juego destacado y retícula por zona, Sur → Norte) · `GamePlayScreen` + `GameActivityViewModel` (carga, guarda el final y muestra el resultado con los widgets de `core/`) · un ViewModel por mecánica (`game_play_viewmodels.dart`) y su vista (`word_search_view`, `crossword_view`, `choice_rounds_view`, `match_view`, `maze_view`, `river_cleaner_view`) |
| Composición | `games_providers.dart` (ADR-0012) |

**Rutas:** `/jugar` · `/jugar/minijuego/:activityId`. Una trivia abre `/jugar/trivia/:lessonId`, que es de `learning`: se navega por ruta, sin importar esa feature. Las Gotas XP de cada tarjeta salen de `progressRulesProvider` (D6), no del código.

**Modelo:**
- Cada documento (`A5`, `B4`, `C7`) trae varias actividades ([ADR-0018](../../../../docs/adr/0018-juegos-como-paginas-con-actividades.md)), y el `id` de la actividad es el `refId` de `game_completed` ([ADR-0017](../../../../docs/adr/0017-refid-por-actividad-en-game-completed.md)).
- Las actividades que en el periódico usan una ilustración se juegan con la adaptación `play` del overlay, y el Limpiador de Ríos va en la página propia `GDR`, sin zona ([ADR-0024](../../../../docs/adr/0024-minijuegos-jugables-y-adaptaciones.md)).

**Para agregar un juego** no hace falta código si la mecánica ya existe: se agrega la actividad, o su `play`, al seed y se corre `python backend/scripts/export_app_content.py`. El exportador rechaza una adaptación que no se pueda terminar, y `game_content_playable_test.dart` juega cada actividad del contenido hasta el final.

**Siguiente:** la revisión docente de las adaptaciones y los relatos interactivos (RF-06).

Estado y pruebas: [docs/TRAZABILIDAD.md](../../../../docs/TRAZABILIDAD.md) §3.
