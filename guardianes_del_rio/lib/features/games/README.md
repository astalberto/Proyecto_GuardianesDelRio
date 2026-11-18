# games — Zona de juegos y minijuegos

**Dueño:** Josué · **Historias:** F3.1 (minijuegos); lista también las trivias de F2.4 · **Requerimientos:** RF-06.

| Capa | Piezas |
|---|---|
| `domain/` | `Game` y `GameConfig`, cuya variante es el tipo de juego (`TriviaConfig`, `WordSearchConfig`, `CrosswordConfig`) · contrato `GameRepository` · `GetGamesUseCase` |
| `data/` | `FakeGameRepository`: 2 trivias y 3 juegos del periódico (sopas de letras de A5 y C7, crucigrama de C7) |
| `presentation/` | `GamesHubScreen` + `GamesHubViewModel` (agrupa por zona, Sur → Norte) + `GameCard` (la trivia se juega; los minijuegos muestran "Próximamente") |
| Composición | `games_providers.dart` (ADR-0012) |

**Rutas:** `/jugar` · `/jugar/minijuego/:gameId` ("Próximamente": RF-06 marca los minijuegos como fase 2). Una trivia abre `/jugar/trivia/:lessonId`, que es de `learning`: se navega por ruta, sin importar esa feature. La recompensa de la tarjeta sale de `progressRulesProvider` (D6), no del código.

**Siguiente:** Limpiador de ríos y Sopa de letras. Antes, rediseñar `Game` para las actividades del periódico y fijar el `refId` por actividad (TODOS.md, P0).

Estado y pruebas: [docs/TRAZABILIDAD.md](../../../../docs/TRAZABILIDAD.md) §3.
