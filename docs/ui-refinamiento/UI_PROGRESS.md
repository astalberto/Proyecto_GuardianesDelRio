# Avance del refinamiento de UI

Rama `feature/ui-refinamiento`, desde `main` (`482f9e2`). Fecha: 2026-12-04. Documentos: `UI_AUDIT.md` (qué se encontró), `UI_REFINEMENT_PLAN.md` (qué se decidió), `IMPLEMENTATION_LOG.md` (qué se cambió y por qué).

## Estado por hallazgo

| # | Hallazgo | Estado | Evidencia antes → después | Dueño que revisa |
|---|---|---|---|---|
| A1 | Sombras recortadas en lo tocable | Hecho | `inicio`: esquinas grises cuadradas en "Río destacado" y en Escanear → sombra suave y redonda | Alberto |
| A2 | Enlace de regreso de 36 | Hecho | Área tocable de 44; el texto no se movió (mismas capturas de encabezado) | Alberto |
| A3 | Alertas sin regreso | Hecho | `alertas`: sin enlace → `← Perfil y progreso` | Alberto |
| A4 | Retícula rígida en Retos | Hecho | `retos_1`, `retos_130`: tarjetas de 155 × ~290 → una columna de tarjetas horizontales a 360; `retos_412_1`: dos columnas con el pie alineado | **Josué** |
| A5 | Pila de botones en Perfil | Hecho | `perfil`: 3–4 botones de píldora → una tarjeta con filas (`GdrNavList`) | Alberto |
| A6 | Filtros cortados en seco | Hecho | `sector`, `mapa`: "Vo" cortado → se desvanece | Alberto |
| A7 | Métrica de Eco-Datos partida | Hecho | `calidad_agua_1`: unidad partida bajo el número → "6 de 6" y la unidad entera debajo | **Cody** |
| A8 | Acordeones sueltos en el sector | Hecho | `sector`: 8 tarjetas → una tarjeta con divisores | **Cody** |
| A9 | Filas sueltas en la cuenca | Hecho | `cuenca`: 3 tarjetas → una tarjeta con divisores | **Cody** |
| A10 | Pestañas sin transición | Hecho (120 ms) | No se ve en una captura fija; revisado en el código y en los tests | Alberto |
| A11 | "Juegos" en Inicio | Hecho | `inicio`: "Juegos" → "Retos" | Alberto |
| A12 | Progreso por segmentos sin transición | Hecho | No se ve en una captura fija; revisado en el código | Alberto |
| A13 | Velo del Limpiador | No hacía falta | El velo ya existía (falso positivo) | — |
| A14 | Enlace de regreso demasiado chico (pedido del equipo) | Hecho | `calidad_agua`, `sector`, `juego_sopa`, `trivia_130`: «← Inicio» a 12 → flecha en un círculo de 32 y el nombre a 14 ExtraBold | Alberto |
| — | Cifras tabulares en el HUD del Limpiador | Hecho (sale de la Fase 5) | El ancho del tiempo y la basura no cambia al contar | **Josué** |

Las capturas "antes" y "después" (33 pantallas, 360 de ancho, texto al 100 % y al 130 %, y Retos a 412) las genera un arnés local que no se commitea (`guardianes_del_rio/.ui_capture/`). Se compararon lado a lado y no se encontraron regresiones.

## Verificación (Fase 5)

### Detector de Impeccable

`impeccable detect --json --changed` y la corrida sobre los 15 archivos `.dart` cambiados: **0 hallazgos**, pero el número cuenta poco.

- En `.dart` el detector solo aplica sus reglas de expresiones regulares.
- Las que necesitan una página analizada (contraste, letra diminuta y otras por elemento) no corren.
- Flutter Web dibuja en un canvas, así que escanear la app servida tampoco le daría elementos que revisar.

El contraste y los tamaños se revisaron contra los tokens del estándar (§3 y §4) y el contraste mínimo de §12.

### Revisión con Make Interfaces Feel Better

| Criterio | Dónde se miró | Resultado |
|---|---|---|
| Sombras en vez de cortes duros; sombras sin recortar | `GdrPressable`, Escanear, tarjetas tocables | Corregido (A1) |
| Radios concéntricos (exterior = interior + relleno) | `GdrNavList`: 20 por fuera y 19 en el recorte interior, por el borde de 1 | Cumple |
| Alineación óptica de íconos | Chevron de 18 en `GdrNavList`; ícono en círculo de 36 con glifo de 18 | Cumple |
| Área táctil ≥ 44 | Enlace de regreso (44), filas de `GdrNavList` (≥ 60), píldoras de filtro (44) | Corregido (A2) |
| Escala al presionar entre 0,95 y 0,98 | Barra inferior y Escanear (0,96), filtros (0,96); filas de lista sin escala (solo resaltado) | Cumple; Escanear subió de 0,94 a 0,96 |
| Transiciones ≤ 150 ms en lo muy frecuente | Cambio de pestaña (120 ms) | Cumple |
| Animaciones interrumpibles | Todas las nuevas son implícitas (`AnimatedContainer`, `AnimatedScale`, `TweenAnimationBuilder`) | Cumple |
| Cifras tabulares en números que cambian | HUD del Limpiador | Corregido (punto 14 del registro) |
| Movimiento con "reducir movimiento" | Barra, segmentos, filtros, `GdrPressable` | Cumple |
| Estados de ícono con transición | Color del ícono de la barra | Cumple |

**Se consideraron y se descartaron:**
- Entrada escalonada de las listas: es una app para operar, se usa todos los días y el escalonado solo retrasaría.
- Resorte en la barra inferior: es movimiento decorativo en una interacción de alta frecuencia.
- Fundido entre íconos de la barra: el cambio de color basta.
- `text-wrap: balance` en títulos: Flutter no lo tiene.
- Desvanecido también al inicio de los filtros: el arranque siempre está alineado al margen.

**Veredicto:** listo para revisión. No queda nada material abierto en la interfaz cambiada.

## Validación (Fase 6)

| Paso | Resultado |
|---|---|
| `node .claude/scripts/verify.mjs --scope=app` (arch-lint, `dart format`, `flutter analyze`, `flutter test`) | **Verde**, 4/4 pasos |
| `flutter test` completo | **471 tests**, todos pasan |
| Revisión de arquitectura del diff | Sin hallazgos bloqueantes. Ningún import entre features ni SDK nuevo; solo colores de `AppColors`; el único texto visible cambiado es "Juegos" → "Retos"; `GdrPressable` sigue exponiendo `button`, `enabled` y `selected`; toda animación nueva respeta "reducir movimiento". El agente `architecture-reviewer` se cortó por el límite de uso de la cuenta, así que esta revisión se hizo a mano sobre el diff. |
| Capturas después (navegación, 360 y 130 %, 412) | Sin regresiones |
| Compilar para Android (`flutter build apk`) | No se corrió: el cambio es solo de widgets y `flutter analyze` y los tests montan cada pantalla |
| Recorrido en un Android físico | **Pendiente.** Toca validar la respuesta al tacto, el resaltado al presionar y el desvanecido de los filtros al deslizar (plan §2.5) |

## Cambios funcionales: ¿siguen haciendo falta?

El pedido pedía definirlos al final y validar, después del refinamiento, si se necesitan. Ninguno se hizo en esta rama.

| # | Candidato | ¿Hace falta? | Por qué | Quién decide |
|---|---|---|---|---|
| F1 | Celdas de al menos 44 en la sopa de letras y el crucigrama | **Sí, pero acotado** | A 360 la sopa tiene 13 columnas en 320, unas 24 por celda, y el refinamiento no cambia eso. Arrastrar el dedo tolera celdas chicas; el otro modo, "toca su primera y su última letra", obliga a acertar una celda de 24. Eso choca con la regla de §8.14 (enmienda E-03): dentro del panel de juego, lo que se toca mide al menos 44. Propuesta mínima: ampliar el área de toque de cada celda sin cambiar el dibujo, o un zoom de la retícula. | Josué |
| F2 | Titular de "Del periódico" que repite la primera sección | **Sí, baja prioridad** | Con los acordeones agrupados (A8) se ve mejor, pero en `sector` el titular "El desafío de recuperar su vínculo con el río Malacatos" sigue repitiéndose como primer acordeón. Se corrige en los seeds (`firebase/seeds/`), no en la interfaz. | Cody |
| F3 | Encabezado del Mapa que se pliega | **No por ahora** | El mapa sigue usable a 360 × 760: zoom, encuadre y el panel que se arrastra. Plegar el encabezado cambiaría el estado de la pantalla. Se vuelve a mirar en el recorrido en el teléfono físico; si ahí el mapa visible se siente corto, se propone con su ADR. | Cody |
| F4 | Quitar "con una persona adulta" (E-02) | **Sí** | Sigue en la cuenca ("Cuídate y cuídalo") y en Eco-Datos ("Desde un lugar seguro"). Va en el trabajo de microcopy de Cody (TODOS), no en esta rama. | Cody |

## Para revisar antes de integrar

- **Módulos ajenos tocados** (CONTRIBUTING.md):
  - `games` (A4 y el HUD): Josué.
  - `rivers` y `water_quality` (A7, A8, A9): Cody.
- **Componente nuevo del sistema de diseño:** `GdrNavList`. Se propone como enmienda E-04 del estándar (lista de destinos en una tarjeta), pendiente de la aprobación de los tres.
- **Enlace de regreso más grande** (A14): cambia §8.3 y `type.link.back`, así que va como enmienda E-05, también pendiente de los tres.
