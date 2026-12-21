# games — Retos (antes Zona de juegos)

**Dueño:** Josué · **Historias:** F3.1 (minijuegos); lista también las trivias de F2.4 · **Requerimientos:** RF-06.

| Capa | Piezas |
|---|---|
| `domain/` | `Game` (la página de una zona o la propia de la app), `GameActivity`, `GameActivityType`, `GameDifficulty` y `GameConfig` (`TriviaConfig`, `WordSearchConfig`, `CrosswordConfig`, `ClassifyConfig`, `EstimateConfig`, `RiverCleanerConfig`, `BridgeConfig`, `DrainConfig`, `RiverbankConfig`) · la partida de cada mecánica en `*_play.dart`, sin Flutter (regla 2): sopa de letras, crucigrama, clasificar tarjetas, estimar, el Limpiador con contrarreloj y, desde ADR-0038, Destapa el puente (`bridge_play.dart`), Antes de que llegue al río (`drain_play.dart`) y Ribera viva (`riverbank_play.dart`) · contratos `GameRepository` y `BestScoreRepository` · `GetGamesUseCase`, `GetGameActivityUseCase`, `CompleteGameActivityUseCase` (`game_completed` por actividad, sin puntaje), `GetBestScoreUseCase` y `RecordScoreUseCase` |
| `data/` | `GameRepositoryImpl` y `game_mappers.dart`: leen `assets/content/games.json`, generado desde `firebase/seeds/games.json`, `app/game_overlay.json` y `app/app_games.json` · `BestScoreRepositoryImpl` y `datasources/best_score_local_source.dart`: el récord por cuenta en `shared_preferences` |
| `presentation/` | `GamesHubScreen` + `GamesHubViewModel` (métricas, reto destacado, retos del río y juegos del periódico por zona, Sur → Norte; cada reto en una fila con `gameNavItem`, ADR-0041) · `GamePlayScreen` + `GameActivityViewModel` (carga, guarda el final y muestra el resultado con los widgets de `core/`; "¿Esto se reporta?" ofrece "Hacer un reporte") · un ViewModel por mecánica y el del récord (`game_play_viewmodels.dart`), y su vista (`word_search_view`, `crossword_view`, `classify_view`, `estimate_view`, `river_cleaner_view`, `bridge_view`, `drain_view`, `riverbank_view`) · `game_widgets.dart` reúne las piezas comunes, entre ellas `SourceNote` (la fuente del periódico, o "Fuente oficial" con "Ver la fuente"), `CategoryButtons` y `GameModeButtons` (con tiempo o "Sin tiempo") |
| Composición | `games_providers.dart` (ADR-0012) |

**Rutas:** `/jugar` (la pestaña Retos, enmienda E-03) · `/jugar/minijuego/:activityId`. Una trivia abre `/jugar/trivia/:lessonId`, que es de `learning`: se navega por ruta, sin importar esa feature. Las Gotas XP de cada tarjeta salen de `progressRulesProvider` (D6), no del código.

**Modelo:**
- Cada documento (`A5`, `B4`, `C7`) trae varias actividades ([ADR-0018](../../../../docs/adr/0018-juegos-como-paginas-con-actividades.md)), y el `id` de la actividad es el `refId` de `game_completed` ([ADR-0017](../../../../docs/adr/0017-refid-por-actividad-en-game-completed.md)).
- Los retos propios de la app van en la página `GDR`, sin zona ([ADR-0024](../../../../docs/adr/0024-minijuegos-jugables-y-adaptaciones.md)). Cada tarjeta y pregunta cita su fuente en el periódico, y la app muestra `sourceLabel` ([ADR-0028](../../../../docs/adr/0028-retos-de-concientizacion-para-jovenes-y-adultos.md)).
- Un dato que el periódico no trae puede citar una fuente oficial del registro `firebase/seeds/app/external_sources.json`, con `{"externalId": "..."}`. El registro solo acepta https de `*.gob.ec` o `faolex.fao.org`, y cada entrada lleva la fecha de revisión y lo que respalda. El exportador agrega `sourceUrl`, y la app lo abre con "Ver la fuente" por el caso de uso de enlaces de `core/` ([ADR-0038](../../../../docs/adr/0038-retos-ambientales-y-fuentes-oficiales.md)).
- Las cinco adaptaciones de ADR-0024 (laberinto, une con líneas, reto visual, detective y encuentra los errores) se retiran con `retired` en el overlay: el seed conserva su texto, pero no llegan a la app.

**Para agregar un reto** no hace falta código si la mecánica ya existe: se agrega la actividad con su `play` a `app/app_games.json` y se corre `python backend/scripts/export_app_content.py`. Por ejemplo, otro mazo de "Mitos y datos", más preguntas de "¿Cuánto crees?", más objetos del desagüe o más tramos de la ribera. El exportador rechaza:
- un reto que no se pueda terminar;
- una fuente que no existe en el periódico ni en el registro;
- una entrada del registro que no es oficial o que nadie cita;
- un tipo que la app ya no juega.

Además, `game_content_playable_test.dart` juega cada actividad del contenido hasta el final.

**Siguiente:** la aprobación de ADR-0028 y ADR-0038, la revisión docente de los textos de los retos y las trivias, recargar `dev` con `SCHEMA_VERSION` 5 y probar en un Android de gama básica el contrarreloj del Limpiador y el arrastre de "Destapa el puente" (ADR-0044).

Estado y pruebas: [docs/TRAZABILIDAD.md](../../../../docs/TRAZABILIDAD.md) §3.
