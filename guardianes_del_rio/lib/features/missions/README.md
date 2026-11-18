# missions — Misiones ambientales y retos

**Dueños:** Josué + Cody · **Historias:** F3.4 · **Requerimientos:** RF-07 y el reto diario de RF-02.

| Capa | Piezas |
|---|---|
| `domain/` | `Mission`, `MissionGoal`, `MissionKind`, `MissionProgress` · contrato `MissionRepository` · `GetActiveMissionsUseCase` (primero el reto diario, luego semanales, especiales y jornadas; dentro de cada tipo, la que vence antes) |
| `data/` | `FakeMissionRepository`: reto diario, misión semanal, misión especial y una vencida; apuntan a contenido de los fakes de `learning` y `games` |
| `presentation/` | `MissionsScreen` + `MissionsViewModel` + `MissionCard` (`missionDestination` lleva a la lección o al juego de la meta; las jornadas de limpieza llevan aviso de seguridad fijo) |
| Composición | `missions_providers.dart` (ADR-0012) |

**Rutas:** `/inicio/misiones` (real) · `/inicio/misiones/:missionId/recorrido` (provisional, F3.4).

**Siguiente:** mostrar el avance de cada misión cuando exista la sesión (F0.3); reto diario en Inicio y jornadas de limpieza con "Unirme" (Sprint 7).

Estado y pruebas: [docs/TRAZABILIDAD.md](../../../../docs/TRAZABILIDAD.md) §3.
