# missions — Misiones ambientales y retos

**Dueños:** Josué + Cody · **Historias:** F3.4 · **Requerimientos:** RF-07 y el reto diario de RF-02.

| Capa | Piezas |
|---|---|
| `domain/` | `WatchMissionsUseCase`: emite en vivo `PlayerProgress.missions` (`MissionStatus` de `core/`) ordenadas: diario, semanal, especial y jornadas; dentro de cada tipo, la que vence antes |
| `data/` | Ninguna: el avance lo calcula el backend (hoy `SimulatedProgressRepository`) y llega con el progreso del jugador (ADR-0016) |
| `presentation/` | `MissionsScreen` + `MissionsViewModel` (`StreamNotifier`): "Para hoy y esta semana" con `MissionCard` (avance, "Termina en", "¡Misión cumplida!") y las especiales en filas con `missionNavItem`, las pendientes primero (ADR-0041) · `missionDestination` lleva a la lección o a Retos |
| Composición | `missions_providers.dart` (ADR-0012) |

**Rutas:** `/jugar/misiones`, una sección de Retos; Inicio muestra la "Misión del día" con "Ver misiones" (ADR-0037). El recorrido de misión se borró hasta que exista F3.4.

**Siguiente:** el mapa del recorrido y las jornadas de limpieza con "Unirme" y el aviso de seguridad: "desde un lugar seguro", sin acercarse al agua (estándar §10 y enmienda E-02).

Estado y pruebas: [docs/TRAZABILIDAD.md](../../../../docs/TRAZABILIDAD.md) §3.
