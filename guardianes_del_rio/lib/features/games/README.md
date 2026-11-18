# games — Zona de juegos y minijuegos

**Dueño:** Josué · **Historias:** F3.1 (minijuegos); lista también las trivias de F2.4 · **Requerimientos:** RF-06.

| Capa | Piezas |
|---|---|
| `domain/` | `Game` (la página de una zona), `GameActivity`, `GameActivityType` y `GameConfig` (`TriviaConfig`, `WordSearchConfig`, `CrosswordConfig`) · contrato `GameRepository` · `GetGamesUseCase` |
| `data/` | `GameRepositoryImpl` y `game_mappers.dart`: leen `assets/content/games.json`, generado desde `firebase/seeds/games.json` y `app/game_overlay.json` |
| `presentation/` | `GamesHubScreen` + `GamesHubViewModel` (agrupa por zona, Sur → Norte) + `PlayableGameCard` y `ComingSoonGameCard` (la trivia se juega; los minijuegos muestran "Próximamente") |
| Composición | `games_providers.dart` (ADR-0012) |

**Rutas:** `/jugar` · `/jugar/minijuego/:activityId` ("Próximamente": RF-06 marca los minijuegos como fase 2). Una trivia abre `/jugar/trivia/:lessonId`, que es de `learning`: se navega por ruta, sin importar esa feature. La recompensa de la tarjeta sale de `progressRulesProvider` (D6), no del código.

**Modelo:** cada documento (`A5`, `B4`, `C7`) trae varias actividades ([ADR-0018](../../../../docs/adr/0018-juegos-como-paginas-con-actividades.md)), y el `id` de la actividad es el `refId` de `game_completed` ([ADR-0017](../../../../docs/adr/0017-refid-por-actividad-en-game-completed.md)).

**Siguiente:** Limpiador de ríos y Sopa de letras.

Estado y pruebas: [docs/TRAZABILIDAD.md](../../../../docs/TRAZABILIDAD.md) §3.
