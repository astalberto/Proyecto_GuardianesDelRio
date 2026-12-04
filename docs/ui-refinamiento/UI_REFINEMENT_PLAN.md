# Plan de refinamiento de UI

Sale de `UI_AUDIT.md` (hallazgos A1–A13). Rama `feature/ui-refinamiento`, desde `main` (`482f9e2`).

## Dirección aprobada (una sola)

**Misma app, con menos fricción.** Se conserva todo lo que define la identidad: paleta, Plus Jakarta Sans, tokens de espaciado y radio, componentes, navegación de cinco destinos y la distribución de cada pantalla. Se corrige lo que la hace sentir tosca, en este orden:

1. **Defectos de acabado** que se repiten en toda la app (sombras recortadas, área táctil corta).
2. **Navegación completa** (el regreso que falta, un solo nombre por destino).
3. **Menos contenedores repetidos:** las listas de cosas parecidas pasan de pilas de tarjetas o botones sueltos a una tarjeta compacta con filas divididas por la línea de borde (§6.2). Es una composición de valores ya declarados: tarjeta compacta (§8.4), ícono en círculo (§7.1), borde de 1 en `color.border.default`.
4. **Medidas que se adaptan al ancho real:** lo que el estándar mide sobre 390 se respeta donde cabe y se reacomoda donde no.
5. **Transiciones de estado** cortas donde hoy hay saltos (`AppMotion.fast`, 180 ms; `AppMotion.press`, 120 ms, en lo que se toca muy seguido), siempre omitidas con "reducir movimiento".

**Fuera de la dirección:** colores nuevos, sombras nuevas, otra familia tipográfica, animaciones decorativas, cambios de copy factual, cambios de reglas o datos.

## Correcciones, por impacto

| Orden | Hallazgo | Cambio | Archivos | Dueño a revisar |
|---|---|---|---|---|
| 1 | A1 | `GdrPressable` pinta la decoración en un `DecoratedBox` fuera del `Material`; el `InkWell` conserva su radio para el resaltado. | `core/widgets/gdr_pressable.dart` | Alberto (sistema de diseño, F0.2) |
| 2 | A2 | Enlace de regreso con área de 44 y el texto en el mismo lugar. | `core/widgets/screen_header.dart` | Alberto |
| 3 | A3 | `← Perfil y progreso` en Alertas de crecida. | `features/notifications/.../flood_alerts_screen.dart` | Alberto |
| 4 | A4 | Retícula adaptable en Retos (2 columnas desde 168 por columna y texto ≤ 115 %; si no, 1 columna con la tarjeta en horizontal) y pie anclado abajo. | `features/games/.../games_hub_screen.dart`, `widgets/game_card.dart` | Josué |
| 5 | A5 | Destinos del Perfil en una tarjeta con filas; nuevo `GdrNavList` en `core/widgets/` para reutilizarlo. | `core/widgets/gdr_nav_list.dart` (nuevo), `features/profile/.../profile_screen.dart` | Alberto |
| 6 | A10 | Fondo y color del destino activo con transición de 120 ms (`AppMotion.press`: cambiar de pestaña es muy frecuente). | `core/widgets/gdr_bottom_bar.dart` | Alberto |
| 7 | A6 | Filtros desplazables con el borde final desvanecido y aire al final. | `core/widgets/gdr_segmented_filters.dart` | Alberto |
| 8 | A7 | Métrica protagonista: valor y unidad en un `Wrap` alineado abajo. | `features/water_quality/.../eco_data_screen.dart` | Cody |
| 9 | A8 | Acordeones de "Del periódico" en una sola tarjeta con divisores. | `features/rivers/.../sector_detail_screen.dart` | Cody |
| 10 | A9 | Filas de "Lo que documenta el periódico" en una sola tarjeta. | `features/rivers/.../river_detail_screen.dart` | Cody |
| 11 | A11 | "Juegos" → "Retos" en los accesos rápidos de Inicio. | `features/home/.../home_screen.dart` | Alberto |
| 12 | A12 | Transición de color en los segmentos de progreso. | `core/widgets/gdr_progress_bar.dart` | Alberto |
| 13 | A13 | ~~Velo detrás de los botones de inicio del Limpiador.~~ No se hace: el velo ya existe (falso positivo de la auditoría). | — | — |
| 14 | MIFB | Cifras tabulares en el HUD del Limpiador (tiempo, puntos y récord no "bailan" al cambiar). Salió de la revisión de Fase 5. | `features/games/.../river_cleaner_view.dart` | Josué |
| 15 | A14 | Enlace de regreso más grande: flecha en un círculo de 32 y el nombre a 14 ExtraBold, en un control de 44. Pedido por el equipo después de la primera revisión. | `core/widgets/screen_header.dart`, `core/theme/app_typography.dart`, `core/theme/app_icons.dart` | Alberto |

Reglas para cada cambio (Fase 4):

- Antes de tocar un componente: qué problema tiene, por qué afecta, si se corrige sin reemplazarlo y cuál es el cambio mínimo (sección 5 del pedido). La respuesta queda en `IMPLEMENTATION_LOG.md`.
- Sin imports entre features ni SDKs nuevos; solo tokens de `core/theme/`. El hook `post-edit` corre `dart format` y `arch-lint` en cada archivo.
- Los textos visibles no cambian salvo A11. Si un test buscaba un texto o un widget que cambió de forma (p. ej. el `→` de los botones de Perfil que pasan a filas), se actualiza el buscador del test, nunca lo que prueba.
- Choques posibles con otras ramas: ninguno. `feature/learning-lecciones-sectores`, que tocaba `games_hub_screen.dart`, ya está en `main` (#22, squash).

## Validación (Fases 5 y 6)

1. Detector y verificadores: `impeccable detect` sobre lo cambiado (es para web; en Flutter se registra lo que aplique) y la revisión con Make Interfaces Feel Better (sombras, radios concéntricos, alineación óptica, estados, movimiento).
2. Capturas "después" con el mismo arnés y comparación lado a lado con las de "antes" (360, 100 % y 130 %).
3. `node .claude/scripts/verify.mjs --scope=app` (dart format, `flutter analyze`, `flutter test`) en verde.
4. `architecture-reviewer` sobre el diff.
5. Pendiente fuera de esta sesión: recorrido en un Android físico (gestos, respuesta al tacto, Mapbox).

## Cambios funcionales: candidatos, a validar después

El pedido limita esta rama a la interfaz. Estos cambios tocarían comportamiento o datos y **no se hacen aquí**; después de aplicar el plan se revisa si siguen haciendo falta (la respuesta va en `UI_PROGRESS.md`).

| # | Candidato | Qué tocaría | Se valida mirando |
|---|---|---|---|
| F1 | Celdas de la sopa de letras y del crucigrama de al menos 44 | La mecánica del juego (retícula más chica, zoom o desplazamiento) y quizá el contenido de `games.json` | Si con el resto del refinamiento las celdas de ~24 siguen siendo un problema real al jugar en el teléfono. |
| F2 | Titular de "Del periódico" que repite la primera sección | Los seeds de sectores (`firebase/seeds/`) | Si, con los acordeones agrupados (A8), la repetición sigue confundiendo. |
| F3 | Encabezado del Mapa que se pliega al subir el panel | El estado de la pantalla del mapa (desplazamiento compartido entre panel y encabezado) | Si con 360 × 760 el mapa visible (~340) sigue quedando corto después de los demás ajustes. |
| F4 | Recordatorio "con una persona adulta" (E-02) | Microcopy de `rivers` y `water_quality` | Se resuelve en el trabajo de microcopy de Cody, no en esta rama. |
