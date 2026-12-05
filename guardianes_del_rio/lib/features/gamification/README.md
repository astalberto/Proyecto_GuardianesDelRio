# gamification — Niveles, insignias y ranking

**Dueño:** Alberto · **Historias:** F3.2 (insignias y niveles), F3.3 (ranking) · **Requerimientos:** RF-08.

| Capa | Piezas |
|---|---|
| `domain/` | `Ranking` y `RankingEntry` (`Ranking.rank`: los empates comparten puesto) · contrato `RankingRepository` (la parte `getRanking` de `GamificationRepository`) · `GetRankingUseCase` |
| `data/` | `SampleRankingRepository`: guardianes de muestra de `gamification.json` más los puntos reales del jugador |
| `presentation/` | *(ADR-0036)* `LevelsScreen`: el nivel actual con lo que falta, el tope de lo repetible, la escalera de 10 niveles con su estado (Logrado, Tu nivel, Por lograr) y cómo ganar Gotas XP, leído de `progressRulesProvider` · `BadgesScreen` (todas las insignias, con `BadgeGrid` de `core/widgets/`) · `RankingScreen` + `RankingViewModel` (podio, fila propia resaltada, nota de privacidad y "Vista de ejemplo") |
| Composición | `gamification_providers.dart` (ADR-0012) |

**Rutas:** `/perfil/niveles` · `/perfil/insignias` · `/perfil/ranking`.

**Niveles (ADR-0036):** el backend publica en `progress/{uid}` el nivel, la escalera (`levels`) y el tope del día (`repeats`); aquí solo se muestran. La celebración "¡Subiste de nivel!" no vive en esta feature: es `LevelUpListener` (`core/widgets/level_up_sheet.dart`), que envuelve el `AppShell`, porque se sube de nivel desde cualquier pestaña.

**Privacidad:** el ranking solo muestra alias; nunca uid, nombre ni escuela (regla 7, SECURITY.md).

**Siguiente:** el ranking agregado del backend por aula y global (F3.3), si D12 lo pide, y los valores finales de D6.

Estado y pruebas: [docs/TRAZABILIDAD.md](../../../../docs/TRAZABILIDAD.md) §3.
