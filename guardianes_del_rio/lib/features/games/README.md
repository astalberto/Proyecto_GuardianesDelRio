# games — Zona de juegos y minijuegos

**Dueño:** Josué · **Historias:** F3.1 (minijuegos); lista también las trivias de F2.4 · **Requerimientos:** RF-06.

| Capa | Piezas |
|---|---|
| `domain/` | `Game` y `GameConfig`, cuya variante es el tipo de juego (`TriviaConfig`, `WordSearchConfig`, `CrosswordConfig`) · contrato `GameRepository` · `GetGamesUseCase` |
| `data/` | `FakeGameRepository`: 2 trivias y 3 juegos del periódico (sopas de letras de A5 y C7, crucigrama de C7) |
| `presentation/` | `GamesHubScreen` + `GamesHubViewModel` (agrupa por zona, Sur → Norte) + `GameCard` |
| Composición | `games_providers.dart` (ADR-0012) |

**Rutas:** `/jugar` (real) · `/jugar/minijuego/:gameId` (provisional, F3.1, Sprint 6). Una trivia abre `/jugar/trivia/:lessonId`, que es de `learning`: se navega por ruta, sin importar esa feature.

**Siguiente:** Limpiador de ríos y Sopa de letras (Sprint 6). Antes, decidir con el equipo cómo se guardan los juegos en Firestore (DATA_MODEL §4, conflicto 2).

Estado y pruebas: [docs/TRAZABILIDAD.md](../../../../docs/TRAZABILIDAD.md) §3.
