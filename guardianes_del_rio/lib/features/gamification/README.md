# gamification — Niveles e insignias

**Dueño:** Alberto · **Historias:** F3.2 (insignias y niveles), F3.3 (ranking) · **Requerimientos:** RF-08.

| Capa | Piezas |
|---|---|
| `presentation/` | *(ADR-0036)* `LevelsScreen`: el nivel actual con lo que falta, el tope de lo repetible, la escalera de 10 niveles con su estado (Logrado, Tu nivel, Por lograr) y cómo ganar Gotas XP, leído de `progressRulesProvider` · `BadgesScreen`: todas las insignias, con `BadgeGrid` de `core/widgets/`. Las insignias y su avance llegan en `PlayerProgress` (`core/`), que solo escribe el backend |

**Rutas:** `/perfil/niveles` · `/perfil/insignias`.

**Niveles (ADR-0036):** el backend publica en `progress/{uid}` el nivel, la escalera (`levels`) y el tope del día (`repeats`); aquí solo se muestran. La celebración "¡Subiste de nivel!" no vive en esta feature: es `LevelUpListener` (`core/widgets/level_up_sheet.dart`), que envuelve el `AppShell`, porque se sube de nivel desde cualquier pestaña.

**Ranking (D12):** el ranking de muestra se borró el 2026-12-04 (ADR-0037): ninguna pantalla lo enlazaba desde ADR-0026. Si D12 decide que hace falta, se hace con datos del backend, alias regulado y sin `uid` (regla 7); el código anterior está en el historial de git. El campo `sampleRanking` de `gamification.json` todavía lo lee `ProgressRules`, pero ninguna pantalla lo usa.

**Siguiente:** los valores finales de D6.

Estado y pruebas: [docs/TRAZABILIDAD.md](../../../../docs/TRAZABILIDAD.md) §3.
