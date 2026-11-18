# gamification — Insignias y ranking

**Dueño:** Alberto · **Historias:** F3.2 (insignias), F3.3 (ranking) · **Requerimientos:** RF-08.

| Capa | Piezas |
|---|---|
| `domain/` | `Ranking` y `RankingEntry` (`Ranking.rank`: los empates comparten puesto) · contrato `RankingRepository` (la parte `getRanking` de `GamificationRepository`) · `GetRankingUseCase` |
| `data/` | `SampleRankingRepository`: guardianes de muestra de `gamification.json` más los puntos reales del jugador |
| `presentation/` | `BadgesScreen` (todas las insignias, con `BadgeGrid` de `core/widgets/`) · `RankingScreen` + `RankingViewModel` (podio, fila propia resaltada, nota de privacidad y "Vista de ejemplo") |
| Composición | `gamification_providers.dart` (ADR-0012) |

**Rutas:** `/perfil/insignias` · `/perfil/ranking`.

**Privacidad:** el ranking solo muestra alias; nunca uid, nombre ni escuela (regla 7, SECURITY.md).

**Siguiente:** el ranking agregado del backend por aula y global (F3.3) y los niveles con nombre de D6.

Estado y pruebas: [docs/TRAZABILIDAD.md](../../../../docs/TRAZABILIDAD.md) §3.
