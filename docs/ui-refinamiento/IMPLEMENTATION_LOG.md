# Registro de implementación — refinamiento de UI

Rama `feature/ui-refinamiento`, desde `main` (`482f9e2`). Cada cambio responde las cuatro preguntas del pedido antes de tocar el componente: qué problema tiene, por qué afecta, si se corrige sin reemplazarlo y cuál es el cambio mínimo. Los hallazgos (A1–A13) están en `UI_AUDIT.md` y el orden en `UI_REFINEMENT_PLAN.md`.

Reglas que se cumplieron en todos los cambios:

- Solo tokens de `core/theme/`, sin colores, radios ni sombras nuevas.
- Sin imports entre features ni SDKs nuevos; el hook `post-edit` corrió `dart format` y `arch-lint` en cada archivo.
- Textos visibles iguales, salvo A11.
- Cada animación nueva se omite con "reducir movimiento" (`MediaQuery.disableAnimationsOf`).

---

## 1. A1 · Sombras recortadas en todo lo tocable

- **Problema:** `GdrPressable` pintaba la decoración con `Ink` dentro de un `Material`, y el `Material` recorta lo que sale de sus límites. La sombra de §6.3 quedaba cortada en un rectángulo, y alrededor de las tarjetas redondeadas y del círculo lima de Escanear se veían esquinas grises cuadradas.
- **Por qué afecta:** está en Inicio, Mapa, Retos y en la barra inferior de todas las pantallas. Es el detalle que más hace ver la app como "tosca".
- **¿Sin reemplazar?** Sí: es el orden de dos widgets, no el componente.
- **Cambio mínimo:** la decoración (fondo, borde y sombra) va en un `DecoratedBox` por fuera; dentro quedan un `Material` transparente y el `InkWell`, con el mismo radio (o `CircleBorder` si la forma es un círculo) para el resaltado.
- **Identidad:** igual. Mismos colores, mismo `AppShadow.card`, mismo resaltado navy al 5 %, mismo escalado al presionar.
- **Archivos:** `lib/core/widgets/gdr_pressable.dart`.
- **Tests:** sin cambios; la API del widget es la misma.
- **Evidencia:** se compararon antes y después la tarjeta "Río destacado" de Inicio y el botón Escanear: sombra suave y redonda en vez de bandas cuadradas.

## 2. A2 · Enlace de regreso de 36 de alto

- **Problema:** el `← Padre` de `ScreenHeader` medía 36 de alto; el estándar (§12, plan §2.1) pide 44 × 44.
- **Por qué afecta:** es el regreso de todas las pantallas internas y cuesta acertarle con el pulgar.
- **¿Sin reemplazar?** Sí.
- **Cambio mínimo:**
  - El encabezado reserva los mismos 36 de antes para la fila del enlace.
  - El área tocable mide 44 y se monta, con un `Stack`, sobre la parte de arriba del sobretítulo, que no es tocable. El texto queda exactamente donde estaba.
  - Para que TalkBack lea primero el enlace y después el sobretítulo, ambos van en contenedores de `Semantics` con `OrdinalSortKey`.
- **Identidad:** el mismo ritmo vertical del encabezado, al píxel.
- **Archivos:** `lib/core/widgets/screen_header.dart`.
- **Tests:** sin cambios; los tests que tocan `← Retos`, `← Inicio`, etc. siguen pasando.

## 3. A3 · Alertas de crecida sin regreso

- **Problema:** era la única pantalla interna sin `← Padre`.
- **Por qué afecta:** la navegación es inconsistente con Insignias, la otra subpantalla de Perfil.
- **¿Sin reemplazar?** Sí: solo se le pasan los parámetros al encabezado que ya tenía.
- **Cambio mínimo:** `backLabel: 'Perfil y progreso'` y `backLocation: AppRoutes.profile`.
- **Archivos:** `lib/features/notifications/presentation/screens/flood_alerts_screen.dart`.
- **Tests:** sin cambios.

## 4. A4 · Retícula rígida en Retos

- **Problema:** a 360 cada columna medía 155 (el estándar la diseña en 169–170 sobre 390). Por eso:
  - el título se partía en 2–3 líneas y los chips se apilaban;
  - cada tarjeta medía ~290 de alto, y al 130 % entraba una y media por pantalla;
  - en filas con alturas distintas, "Jugar →" quedaba a media tarjeta.
- **Por qué afecta:** la pantalla medía ~3 000 de alto y costaba comparar y elegir un reto.
- **¿Sin reemplazar?** Sí: la misma `PlayableGameCard` con el mismo contenido, en dos disposiciones.
- **Cambio mínimo:**
  - La sección decide con un `LayoutBuilder`: hay 2 columnas si cada una mide al menos 168 y el texto no supera el 115 %, que es la medida del estándar; si no, la sección va en una columna.
  - En la columna única, la tarjeta pasa a horizontal: ícono a la izquierda y, debajo del texto, un pie con los chips y "Jugar →" en la misma fila.
  - En la retícula, un `Spacer` ancla el pie abajo para que "Jugar →" se alinee entre las dos tarjetas de la fila.
- **Identidad:** la misma tarjeta, con el mismo ícono, chips, colores y radio. A 390 o más, con texto normal, se ve igual que antes.
- **Archivos:** `lib/features/games/presentation/screens/games_hub_screen.dart` y `lib/features/games/presentation/widgets/game_card.dart`.
- **Tests:** el test "los retos se muestran de dos en dos" afirmaba la retícula fija. Se reemplazó por el grupo "retícula de retos", que prueba la regla nueva:
  - a 360 y 130 % los retos van en una columna;
  - a 412 y 100 % van de dos en dos.
- **Evidencia:** capturas `retos_1` (360) y `retos_412_1` (412).

## 5. A5 · Pila de botones iguales en Perfil

- **Problema:** había hasta 4 botones secundarios de ancho completo, uno tras otro (Insignias, Misiones, Alertas, Administración), además de los de la cuenta.
- **Por qué afecta:** la jerarquía queda plana. Un destino pesa lo mismo que una acción, y la pantalla se siente pesada.
- **¿Sin reemplazar?** Los botones siguen siendo botones para las acciones (cuenta, "Cerrar sesión"). Solo los destinos pasan a una lista.
- **Cambio mínimo:**
  - Nuevo `GdrNavList` en `core/widgets/`. Es una tarjeta compacta (§8.4) con una fila de al menos 60 por destino: ícono en círculo (§7.1), nombre y chevron.
  - Las filas se separan con la línea de borde (§6.2), que arranca donde empieza el texto.
  - El resaltado de las filas de los extremos se recorta a las esquinas de la tarjeta.
  - Lo usan el perfil con cuenta (Insignias, Misiones, Alertas), el invitado (Alertas) y Administración.
- **Identidad:** compone valores ya declarados (tarjeta, ícono en círculo, borde, `AppText.button`) y no inventa ninguno. La flecha `→` del texto pasa a ser un chevron.
- **Archivos:** `lib/core/widgets/gdr_nav_list.dart` (nuevo) y `lib/features/profile/presentation/screens/profile_screen.dart`.
- **Tests:** `profile_screen_test.dart` buscaba "Ver todas las insignias →" y "Ver misiones →"; ahora busca el texto sin la flecha. Lo que prueba (que cada fila lleva a su pantalla) no cambió.
- **Propuesta:** documentar `GdrNavList` en el estándar como enmienda (E-04) cuando el grupo la apruebe.

## 6. A10 · Cambio de pestaña sin transición

- **Problema:** el fondo del destino activo aparecía y desaparecía de golpe.
- **Por qué afecta:** la navegación principal se siente rígida.
- **¿Sin reemplazar?** Sí.
- **Cambio mínimo:**
  - El fondo pasa de un `Container` a un `AnimatedContainer`.
  - El color del ícono y de la etiqueta va con un `TweenAnimationBuilder`.
  - Duración: `AppMotion.press`, 120 ms. El plan decía 180, pero una interacción tan frecuente debe quedar por debajo de 150 ms (Make Interfaces Feel Better).
  - El escalado al presionar se igualó a 0,96 en los destinos y en Escanear, que tenía 0,94.
- **Identidad:** la misma barra. El peso de la etiqueta sigue marcando el destino activo sin depender del color.
- **Archivos:** `lib/core/widgets/gdr_bottom_bar.dart`.
- **Tests:** sin cambios.

## 7. A6 · Filtros cortados en seco

- **Problema:** en la ficha de sector la última píldora se cortaba contra un borde invisible ("Vo").
- **Por qué afecta:** parece un error y no dice que hay más opciones.
- **¿Sin reemplazar?** Sí.
- **Cambio mínimo:**
  - Un `ShaderMask` desvanece los últimos 32 de la fila.
  - El margen final del desplazamiento sube a 32, para que la última píldora pueda salir entera del desvanecido.
  - Si todas las píldoras caben (Eco-Datos), ninguna queda bajo el desvanecido.
- **Identidad:** las mismas píldoras. El desvanecido es una máscara de opacidad, no un color nuevo.
- **Archivos:** `lib/core/widgets/gdr_segmented_filters.dart`. Aplica en Mapa, ficha de sector y Eco-Datos.
- **Tests:** sin cambios.

## 8. A7 · Métrica de Eco-Datos partida

- **Problema:** el valor ("6 de 6") y la unidad ("sectores documentan contaminación") iban en un solo `Text.rich`. La unidad se partía y su segunda línea quedaba debajo del número.
- **Por qué afecta:** la métrica se leía entrecortada; §4.3 pide valor y unidad separados.
- **¿Sin reemplazar?** Sí.
- **Cambio mínimo:** dos bloques en un `Wrap` alineado abajo. Si la unidad no cabe al lado del número, baja entera. La lectura para TalkBack ("6 de 6 sectores documentan contaminación") no cambia.
- **Archivos:** `lib/features/water_quality/presentation/screens/eco_data_screen.dart` (módulo de Cody).
- **Tests:** sin cambios.

## 9. A8 · Acordeones de "Del periódico" en tarjetas sueltas

- **Problema:** hasta 8 acordeones, cada uno en su tarjeta con borde y radio 20.
- **Por qué afecta:** forman una pila de cápsulas que compite con el resto de la ficha.
- **¿Sin reemplazar?** Sí: el mismo `MoreInfo` por sección.
- **Cambio mínimo:** una sola tarjeta compacta con los acordeones separados por la línea de borde.
- **Archivos:** `lib/features/rivers/presentation/screens/sector_detail_screen.dart` (módulo de Cody).
- **Tests:** sin cambios.

## 10. A9 · Filas de "Lo que documenta el periódico" en tarjetas sueltas

- **Problema:** tres filas informativas en tres tarjetas.
- **Cambio mínimo:** una tarjeta compacta, con las filas divididas por la línea de borde y en el mismo orden de `SectorTopic`.
- **Archivos:** `lib/features/rivers/presentation/screens/river_detail_screen.dart` (módulo de Cody).
- **Tests:** sin cambios.

## 11. A11 · "Juegos" en Inicio

- **Problema:** el acceso rápido decía "Juegos" y llevaba a la pestaña Retos (E-03, ADR-0028).
- **Cambio mínimo:** la etiqueta dice "Retos". Es el único texto visible que cambió.
- **Archivos:** `lib/features/home/presentation/screens/home_screen.dart`.
- **Tests:** sin cambios; ningún test buscaba "Juegos" en Inicio.

## 12. A12 · Progreso por segmentos sin transición

- **Problema:** los segmentos de la trivia cambiaban de color de golpe al responder.
- **Cambio mínimo:** cada segmento es un `AnimatedContainer` con `AppMotion.fast` (180 ms), sin animación con "reducir movimiento".
- **Archivos:** `lib/core/widgets/gdr_progress_bar.dart`.
- **Tests:** sin cambios.

## 13. A13 · Velo del Limpiador — no se hizo

Al abrir el código se vio que el panel ya pone un velo `navyDeep` al 70 % detrás de los botones de inicio. En la captura los íconos del río se ven atenuados, no a través de los botones. Fue un falso positivo de la auditoría y no se tocó nada.

## 14. Cifras tabulares en el HUD del Limpiador (sale de la revisión de Fase 5)

- **Problema:** el contrarreloj cambia cada segundo, y la basura sacada cada vez que se toca un objeto. Con cifras proporcionales, el texto "baila" de ancho.
- **Cambio mínimo:** `fontFeatures: [FontFeature.tabularFigures()]` en el valor del HUD.
- **Archivos:** `lib/features/games/presentation/widgets/river_cleaner_view.dart` (módulo de Josué).
- **Tests:** sin cambios.

## 15. A14 · Enlace de regreso demasiado chico (pedido del equipo)

- **Problema:** después de A2 el enlace se podía tocar bien, pero seguía viéndose chico:
  - letra de 12 (`type.link.back`) y una flecha "←" de texto, fina en Plus Jakarta Sans;
  - debajo, un título de 27;
  - y justo debajo, un sobretítulo del mismo teal, así que los dos textos chicos se confundían.
- **Por qué afecta:** es la única manera visible de volver en todas las pantallas internas. El equipo lo marcó en la revisión de la rama.
- **¿Sin reemplazar?** Sí: el mismo enlace, en el mismo lugar, con el mismo destino y el mismo texto (el nombre del padre).
- **Cambio mínimo:**
  - La flecha pasa a ser el ícono `arrowLeft` de Lucide (`AppIcons.back`), de 18 y en teal, dentro de un círculo de 32 blanco con la línea de borde. Es el aspecto de los filtros sin elegir. Se probó primero con fondo `tint`, pero sobre el fondo de la página casi no se veía.
  - El nombre del padre sube a 14 ExtraBold, el tamaño de `type.button`, en teal y en una línea.
  - Todo el control mide 44 de alto, con resaltado de píldora al presionar. Ya no hace falta la superposición de A2, y el encabezado crece 8.
  - El control tiene su propio nodo de `Semantics`: TalkBack lo anuncia como "Volver a {Padre}", botón, aparte del sobretítulo.
- **Identidad:** el mismo teal de los enlaces (§3), un ícono de la familia Lucide (§7) y valores de la escala. No hay colores ni tamaños nuevos.
- **Archivos:** `lib/core/widgets/screen_header.dart`, `lib/core/theme/app_typography.dart` (`linkBack`) y `lib/core/theme/app_icons.dart` (`back`).
- **Tests:** cuatro tests buscaban el texto "← Retos", "← Inicio" o "← Explora"; ahora buscan la etiqueta accesible "Volver a …", que es lo que anuncia el lector de pantalla. Lo que prueban (que el enlace existe y lleva al padre) no cambió.
- **Propuesta:** enmienda E-05 del estándar (cambia §8.3 y `type.link.back` en §4.2).
