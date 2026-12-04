# Auditoría de UI — refinamiento de la app (rama `feature/ui-refinamiento`)

**Fecha:** 2026-12-03 · **Base:** `main` en `482f9e2` · **Alcance:** solo interfaz de `guardianes_del_rio/lib`; sin cambios de comportamiento, reglas de negocio ni contratos.
**Autoridad visual:** `docs/ESTANDAR_DE_DISENO.md` (tokens, componentes y patrones). Lo que se propone aquí usa solo valores declarados en él.

## Cómo se obtuvo la evidencia

- **Capturas:** 32 pantallas de la app real en modo local (contenido empaquetado de `assets/content/`, mapa esquemático), a 360 de ancho, con el texto al 100 % (pantalla completa) y al 130 % (primer pliegue), con las fuentes del `FontManifest` y las sombras reales. Las genera un arnés de `flutter test` que no se commitea (`guardianes_del_rio/.ui_capture/`, excluido en `.git/info/exclude`).
  - Ojo: `flutter test` pinta las sombras como bloques sólidos por defecto (`debugDisableShadows`). Las capturas de esta auditoría las tienen activadas; cualquier golden futuro debe hacer lo mismo o verá "franjas" que no existen en el teléfono.
- **Código:** lectura de `core/theme/`, `core/widgets/`, `core/navigation/` y de las pantallas de cada feature.
- **Lo que no se pudo verificar aquí:** el comportamiento en un Android físico (gestos, tiempos de respuesta reales, Mapbox) y la ilustración de Lewy. Quedan para la validación en el teléfono (plan §2.5).

## Puntaje técnico (Impeccable, auditoría nativa)

| # | Dimensión | Puntaje | Hallazgo principal |
|---|---|---|---|
| 1 | Accesibilidad | 3 | El enlace de regreso mide 36 de alto (el estándar pide 44); el resto tiene etiquetas, `Semantics`, 130 % probado y "reducir movimiento" respetado. |
| 2 | Rendimiento | 3 | Listas largas con `ListView(children:)`; a este tamaño de contenido no se nota. |
| 3 | Apariencia y tokens | 3 | Tokens centralizados y bien usados; algunos tamaños de letra sueltos (`fontSize: 12/14/20`) y no hay tema oscuro (el estándar no lo define). |
| 4 | Conformidad con la plataforma | 3 | Navegación y transiciones correctas; las sombras de lo tocable se recortan en un rectángulo. |
| 5 | Adaptabilidad | 2 | La retícula de 2 columnas de Retos es rígida a 360 y con texto grande; vertical por decisión del proyecto. |
| **Total** | | **14/20** | **Bueno:** atender adaptabilidad y los detalles de acabado. |

**Veredicto de plataforma:** se lee como app nativa, no como web portada. Lo que da la sensación de "tosco" no es la identidad (paleta, tipografía y componentes están bien resueltos y son consistentes), sino un puñado de defectos de acabado que se repiten en toda la app: sombras cortadas en las esquinas, pilas de botones iguales, tarjetas angostas y altas, y cortes duros donde el contenido sigue.

## Hallazgos

Prioridad: **P1** dificulta una tarea o viola el estándar/la guía de plataforma · **P2** molestia con alternativa · **P3** pulido.

| # | Pantalla | Componente | Problema | Evidencia | Impacto | Corrección propuesta | Prioridad |
|---|---|---|---|---|---|---|---|
| A1 | Toda la app (tarjetas tocables, botón Escanear) | `GdrPressable` | La decoración se pinta con `Ink` dentro del `Material`, que recorta lo que sale de sus límites: la sombra de §6.3 queda cortada en un rectángulo y se ven esquinas grises cuadradas alrededor de tarjetas redondeadas y del círculo lima. | `core/widgets/gdr_pressable.dart:64`; capturas `inicio` (tarjeta "Río destacado", barra inferior) y `cuenca`. | Es el detalle que más "ensucia" la percepción de calidad: aparece en Inicio, Mapa, Retos y en la barra inferior de todas las pantallas. | Pintar la decoración (fondo, borde y sombra) en un `DecoratedBox` por fuera del `Material` y dejar dentro solo el `InkWell` con su radio. Mismo aspecto, sombra suave y redonda. | P1 |
| A2 | Todas las pantallas internas | `ScreenHeader`, enlace `← Padre` | El área táctil mide 36 de alto. | `core/widgets/screen_header.dart:52`; estándar §12 (44 × 44). | Cuesta acertarle con el pulgar; incumple el checklist de accesibilidad. | Área de 44 sin mover el texto: el área táctil se extiende hacia abajo, por encima del sobretítulo (que no es tocable), para que el ritmo del encabezado no cambie. | P1 |
| A3 | Alertas de crecida (`/perfil/alertas`) | Encabezado | Es la única pantalla interna sin enlace de regreso. | `features/notifications/presentation/screens/flood_alerts_screen.dart:33`; captura `alertas`; estándar §8.3 y §13. | Navegación inconsistente: en las demás subpantallas de Perfil (Insignias) sí hay `← Perfil y progreso`. | Agregar `← Perfil y progreso` hacia `/perfil`. | P1 |
| A4 | Retos (`/jugar`) | Retícula de `PlayableGameCard` | A 360 cada columna mide 155 (el estándar la diseña en 169–170 sobre 390): el título se parte en 2–3 líneas, los chips de dificultad y recompensa se apilan y cada tarjeta mide ~290 de alto. Al 130 % entra una tarjeta y media por pantalla. Además, en una fila con alturas distintas, "Jugar →" queda a media tarjeta en vez de alinearse abajo. | `features/games/presentation/screens/games_hub_screen.dart:163`, `widgets/game_card.dart:33-80`; capturas `retos_1`, `retos_130`. | La pantalla de Retos mide ~3 000 de alto; cuesta comparar y elegir un reto. | Retícula adaptable: 2 columnas cuando cada una mide al menos 168 y el texto no está agrandado más de 115 %; si no, una columna con la misma tarjeta compacta en horizontal (ícono a la izquierda, chips en una fila). En la retícula, el pie (chips + "Jugar →") se ancla abajo. | P1 |
| A5 | Perfil | Accesos a Insignias, Misiones, Alertas y Administración | Hasta 4 botones secundarios de ancho completo, iguales, uno tras otro, más los de la cuenta y "Cerrar sesión". | `features/profile/presentation/screens/profile_screen.dart:164-177, 205-218, 236-240`; captura `perfil`. | Jerarquía plana: todo pesa lo mismo y la pantalla se siente pesada; los botones de píldora están pensados para acciones, no para una lista de destinos. | Agrupar los destinos en una sola tarjeta compacta con filas (ícono en círculo, texto, chevron) separadas por la línea de borde. Las acciones de la cuenta y "Cerrar sesión" siguen como botones. | P2 |
| A6 | Ficha de sector | Filtros Historia · Naturaleza · Cuidados · Voces | La fila desplazable está dentro del margen de 20: la última píldora se corta en seco contra un borde invisible ("Vo"). | `features/rivers/presentation/screens/sector_detail_screen.dart:74`, `core/widgets/gdr_segmented_filters.dart`; captura `sector`. | Parece un error de diseño; no comunica que hay más opciones. | Desvanecer el borde final de la fila y dejarle aire al final para que el corte se lea como "desliza para ver más". | P2 |
| A7 | Eco-Datos | Métrica protagonista de la tarjeta héroe | Valor y unidad van en un solo `Text.rich`: si la unidad es larga ("sectores documentan contaminación") se parte y la segunda línea queda pegada al margen izquierdo, debajo del número. | `features/water_quality/presentation/screens/eco_data_screen.dart:259-275`; captura `calidad_agua_1`. | La métrica se lee entrecortada; §4.3 pide separar valor y unidad. | Valor y unidad como dos bloques en un `Wrap` alineado por abajo: si la unidad no cabe al lado, baja entera. | P2 |
| A8 | Ficha de sector · "Del periódico" | `_SectionCard` (acordeones) | Hasta 8 acordeones, cada uno en su tarjeta con borde y radio 20, separados por 8. | `sector_detail_screen.dart:182, 212-249`; captura `sector`. | Una pila de cápsulas que compite con todo lo demás. | Una sola tarjeta compacta con los acordeones separados por la línea de borde. | P2 |
| A9 | Detalle de cuenca · "Lo que documenta el periódico" | `_TopicRow` | Tres filas informativas en tres tarjetas separadas. | `features/rivers/presentation/screens/river_detail_screen.dart:141, 196-240`; captura `cuenca`. | Mismo peso visual repetido que A8. | Una tarjeta compacta con las filas divididas por la línea de borde. | P3 |
| A10 | Barra inferior (todas) | `_BarItem` | El fondo del destino activo aparece y desaparece de golpe al cambiar de pestaña. | `core/widgets/gdr_bottom_bar.dart:93`. | La navegación principal se siente rígida. | Transición corta del fondo y del color, omitida con "reducir movimiento". Se implementó con `AppMotion.press` (120 ms) y no con 180: cambiar de pestaña es muy frecuente y conviene quedarse por debajo de 150 ms. | P2 |
| A11 | Inicio · Accesos rápidos | Tercer acceso | Dice "Juegos" y lleva a la pestaña que se llama Retos (enmienda E-03). | `features/home/presentation/screens/home_screen.dart:306`. | Dos nombres para lo mismo. | "Retos". | P2 |
| A12 | Trivia y retos | `GdrSegmentedProgress` | Los segmentos cambian de color sin transición al responder. | `core/widgets/gdr_progress_bar.dart:55-91`. | Se pierde la confirmación visual del avance. | Transición de color de 180 ms, sin animación con "reducir movimiento". | P3 |
| A13 | Limpiador de Ríos | Botones de inicio sobre el panel | "Contrarreloj" y "Sin tiempo" flotan sobre los objetos del río sin velo: los íconos se ven a través de los botones. | `features/games/presentation/widgets/river_cleaner_view.dart:292`; captura `juego_limpiador`. | Ruido visual en el momento de decidir. | ~~Velo navy translúcido detrás de los botones de inicio.~~ **Descartado al implementar:** el panel ya tiene un velo `navyDeep` al 70 % detrás de los botones (`river_cleaner_view.dart`); en la captura los íconos se ven atenuados, no a través de los botones. Falso positivo, sin cambio. | P3 |

| A14 | Todas las pantallas internas | `ScreenHeader`, enlace `← Padre` | *(Revisión del equipo, 2026-12-04.)* El enlace es demasiado chico: letra de 12 (`type.link.back`) y una flecha de texto fina, debajo de un título de 27 y pegado a un sobretítulo del mismo teal. A2 arregló el área táctil, pero no lo que se ve. | Capturas `calidad_agua`, `sector`, `juego_sopa`, `alertas`, `trivia_130`. | Cuesta encontrar cómo volver; se confunde con el sobretítulo. | Flecha de Lucide en un círculo de 32 (blanco con la línea de borde, como los filtros sin elegir) y el nombre del padre a 14 ExtraBold (tamaño de `type.button`), en teal; todo el control mide 44 de alto. Enmienda E-05. | P1 |

### Hallazgos que no se corrigen en esta rama

| # | Pantalla | Problema | Por qué no aquí |
|---|---|---|---|
| N1 | Detalle de cuenca, Eco-Datos | El recordatorio dice "con una persona adulta", que la enmienda E-02 quitó. | Es microcopy de la feature de Cody y ya hay un trabajo de microcopy en curso (`feature/learning-lecciones-sectores` recupera #20 y deja pendiente lo de Cody y `core/`). No se toca para no chocar. |
| N2 | Sopa de letras y crucigrama | Las celdas miden ~24 a 360 (menos de 44). | Es la mecánica del juego: agrandarlas pide otra retícula o zoom (ver "Cambios funcionales" en el plan). |
| N3 | Mapa | Cabecera de marca + encabezado + filtros dejan ~340 de alto para el mapa a 360 × 760. | Pide replantear la pantalla (encabezado que se pliega), no un ajuste. Queda propuesto. |
| N4 | Ficha de sector | El titular de "Del periódico" repite el título de la primera sección. | Es contenido de los seeds, no interfaz. |
| N5 | Toda la app | No hay tema oscuro. | El estándar define solo el tema claro. |

## Patrones sistémicos

- **Sombras recortadas** en todo lo tocable que lleva sombra: una sola causa en `GdrPressable` (A1).
- **Repetición de contenedores iguales** (A5, A8, A9): listas de cosas parecidas resueltas como pilas de tarjetas o botones sueltos, en vez de una tarjeta con filas.
- **Medidas pensadas para 390 aplicadas a 360**: la retícula de 2 columnas (A4) y la fila de filtros dentro del margen (A6).
- **Estados que cambian sin transición** en la navegación y el progreso (A10, A12), aunque el resto de la app sí anima con `AppMotion` y respeta "reducir movimiento".

## Lo que funciona y se conserva

- Tokens completos y usados con disciplina (`AppColors`, `AppText`, `AppSpace`, `AppRadius`, `AppMotion`); una sola tarjeta héroe por pantalla.
- Encabezado interno con su orden canónico, estados de carga, vacío y error (E-01) consistentes, y la mascota en los vacíos.
- Accesibilidad trabajada: `Semantics` en íconos y métricas, `MergeSemantics` en tarjetas tocables, `liveRegion` en avisos, 130 % cubierto por los tests de widgets.
- Movimiento corto y con propósito, siempre con la alternativa de "reducir movimiento".
- Formularios claros: obligatorio/opcional explícito, botón deshabilitado con la razón debajo, aviso de seguridad y de privacidad.
