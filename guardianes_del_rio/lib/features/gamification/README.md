# gamification — Insignias

**Dueño:** Alberto · **Historias:** F3.2 (insignias), F3.3 (ranking) · **Requerimientos:** RF-08.

| Capa | Piezas |
|---|---|
| `presentation/` | `BadgesScreen`: todas las insignias, con `BadgeGrid` de `core/widgets/`. Las insignias y su avance llegan en `PlayerProgress` (`core/`), que solo escribe el backend |

**Rutas:** `/perfil/insignias`.

**Ranking (D12):** el ranking de muestra se borró el 2026-12-04 (ADR-0036): ninguna pantalla lo enlazaba desde ADR-0026. Si D12 decide que hace falta, se hace con datos del backend, alias regulado y sin `uid` (regla 7); el código anterior está en el historial de git. El campo `sampleRanking` de `gamification.json` todavía lo lee `ProgressRules`, pero ninguna pantalla lo usa.

Estado y pruebas: [docs/TRAZABILIDAD.md](../../../../docs/TRAZABILIDAD.md) §3.
