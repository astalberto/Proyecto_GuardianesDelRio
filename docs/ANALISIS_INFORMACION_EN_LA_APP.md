# Análisis: qué información muestra la app y dónde

> **Fecha:** 2026-12-04, sobre la rama `feature/mvp-cierre`.
> **Cómo se hizo:** leyendo el código de las rutas (`core/navigation/`) y de las pantallas (`features/*/presentation/`): qué muestra cada una y a dónde lleva cada botón. No se probó en un teléfono; las rutas y los enlaces citados se pueden comprobar en el código.
> **Qué es:** un diagnóstico con propuestas. No cambia código. Mover rutas toca `core/navigation/`, que es compartido (cambio aprobado por los tres), y cambiar la barra inferior es una enmienda del estándar (§8.2).
> **Aplicado:** los cambios 1 a 14, en la rama `feature/app-informacion-reorganizada` ([ADR-0037](adr/0037-reorganizacion-de-la-informacion-de-la-app.md) y enmienda E-07), sin la aprobación de los tres; difiere en que se conserva el tema `flood-alerts` en vez de crear `flood-alerts-todas`. El 15 (sensores reales) espera a D5.

---

## 1. Resumen

La app tiene buena información, pero varias piezas están **donde se programaron y no donde la persona las buscaría**. Los cinco problemas más importantes:

1. **"Mis reportes" no tiene entrada.** Solo se llega desde la confirmación, justo después de enviar un reporte. Quien reportó ayer no tiene cómo ver si lo aprobaron.
2. **Reportar es la acción principal del producto (ADR-0026), pero no tiene lugar propio.** Sus pantallas cuelgan de Mapa, y el botón central de la barra es Escanear, que está en "Próximamente".
3. **La información de inundaciones está repartida en tres pestañas** que no se enlazan entre sí: las alertas en Perfil, los datos en Eco-Datos (Inicio) y el filtro en Mapa.
4. **Una lección y su trivia están en pestañas distintas.** Al terminar la lección, "Hacer la trivia" salta de Inicio a Retos.
5. **Hay nombres que chocan:** "Reto diario" es una misión y no un reto, y "Explora" significa tres cosas.
**Lo que dijo el equipo (2026-12-04):** Eco-Datos conserva "Sensores", porque los sensores se van a incorporar, aunque todavía no hay nada especificado (D5). Además de los datos del periódico, puede mostrar lo del INAMHI.

Los avisos al estilo de los SMS de emergencia ("en esta zona hay peligro", "se anunciaron lluvias fuertes") se mencionaron **como ejemplo** de cómo se podría aprovechar el INAMHI. No son una decisión. H11 lo deja como idea por explorar.

---

## 2. Inventario: qué hay en cada pestaña

```
Bienvenida (/bienvenida)      pilares "Explora · Aprende · Reporta", crear cuenta, Google, sin cuenta
│
├─ INICIO (/inicio)
│   ├─ tarjeta del jugador (alias, nivel, racha, Gotas XP y barra al siguiente nivel)
│   ├─ Río destacado (foto, especies, sectores, dato curioso)
│   ├─ vista previa del mapa (no interactiva, abre Mapa)
│   ├─ "Reto diario" (en realidad, la misión diaria) → Retos / Misiones
│   ├─ Accesos rápidos: Historia viva → Explora · Eco-Datos · Retos
│   ├─ botón "Generar reporte" → /mapa/reportes/nuevo (cambia a la pestaña Mapa)
│   ├─ Explora (/inicio/explora): las 14 lecciones por zona → Lección
│   ├─ Eco-Datos (/inicio/calidad-agua): "Sensores y calidad del agua", datos editoriales por río
│   ├─ Misiones (/inicio/misiones)
│   └─ Escáner y QR completado: "Próximamente"
│
├─ MAPA (/mapa)               filtros: Todo · Inundación · Contaminación · Deslaves · Reportes
│   ├─ panel del sector o del río (métricas, reportes aprobados, "Crear reporte en este sector")
│   ├─ Ficha del río (/mapa/cuenca/:id): fotos, ¿Sabías que…?, sectores, lección, reporte
│   ├─ Ficha del sector (/mapa/sector/:id): Historia · Naturaleza · Cuidados, servicios, lluvia, voces
│   ├─ Nuevo reporte (/mapa/reportes/nuevo) → Confirmación
│   ├─ Mis reportes (/mapa/reportes)          ← solo se llega desde la Confirmación
│   └─ Detalle del reporte (/mapa/reportes/:id)
│
├─ [ESCANEAR]                 botón central lima → "Próximamente" (D1 sin aprobar)
│
├─ RETOS (/jugar)             retos del río y del periódico, con Gotas XP
│   ├─ Trivia (/jugar/trivia/:id) → Resultado (vuelve a Retos o a Perfil)
│   └─ Minijuego (/jugar/minijuego/:id) → "¿Viste algo así? Hacer un reporte"
│
└─ PERFIL (/perfil)
    ├─ tarjeta del jugador (la misma de Inicio)
    ├─ métricas: trivias · lecciones · misiones
    ├─ Álbum de insignias + "Ver todas las insignias" (/perfil/insignias)
    ├─ lista: Ver insignias · Ver misiones (→ Inicio) · Alertas de crecida (/perfil/alertas)
    ├─ Tu cuenta: alias, foto, verificar correo, cambiar contraseña
    ├─ Administración (solo admin) → panel con reportes, usuarios, juegos y quizzes
    ├─ Tu privacidad
    ├─ Cerrar sesión · Eliminar mi cuenta
    └─ Ranking (/perfil/ranking): existe, sin enlace (D12)
```

**Entradas para crear un reporte: 6.** Inicio, la ficha del río, la ficha del sector, el panel del mapa, el final de un reto y las misiones de tipo reporte.
**Entradas para ver los propios reportes: 0** (además de la confirmación).

---

## 3. Hallazgos

### H1 · "Mis reportes" no tiene entrada · crítico

- **Qué pasa:** `AppRoutes.reports` solo se usa dentro de `reports/presentation/screens/report_screens.dart`: en la confirmación y en el regreso desde el detalle. Ni Perfil, ni Inicio, ni Mapa enlazan a la lista.
- **Por qué importa:**
  - El ciclo del reporte (ADR-0034) agrega un historial con fechas y un aviso por push cuando cambia el estado. Sin una entrada, ese historial no se ve.
  - El aviso de la moderación dice *"Quien lo hizo verá el cambio en 'Mis reportes'"* (`admin_widgets.dart`). Esa promesa hoy no se puede cumplir.
- **Dónde debería estar:** en **Perfil**, como "Mis reportes" con el número de pendientes, porque es información personal. También como acceso desde Inicio (ver H2).

### H2 · Reportar no tiene lugar propio

- **Qué pasa:**
  - Las rutas de reportes cuelgan de Mapa (`/mapa/reportes/...`). Por eso "Generar reporte" en Inicio, en un reto o en una misión **cambia de pestaña a Mapa**.
  - El regreso dice siempre "Mapa de cuencas", aunque la persona haya venido de Inicio.
  - El botón central de la barra, el más visible, abre "Escáner QR · Muy pronto". Los tótems (D1) ni siquiera están aprobados.
- **Por qué importa:** ADR-0026 define la app como una *"plataforma informativa y de reportes ciudadanos"*, y la Bienvenida promete "Explora · Aprende · **Reporta**". Pero la barra dice Inicio · Mapa · Escanear · Retos · Perfil: reportar no aparece.
- **Opciones:**
  - **A (recomendada):** mientras no existan los tótems, el botón central pasa a ser **Reportar** (abre "Nuevo reporte" y da acceso a "Mis reportes"). Cuando D1 se apruebe, Escanear vuelve o se suma dentro de Reportar. Es una enmienda del estándar §8.2 (E-07) y un cambio en `core/navigation/` y `core/widgets/gdr_bottom_bar.dart`.
  - **B (mínima):** mantener la barra y sacar las rutas de reportes de Mapa a una rama propia (`/reportes/...`) o a Perfil, para que crear un reporte no cambie de pestaña. Se suman "Mis reportes" en Perfil y en Inicio.

### H3 · Las inundaciones están en tres pestañas que no se enlazan

| Dónde | Qué muestra | Pestaña |
|---|---|---|
| Alertas de crecida (`/perfil/alertas`) | Alertas vigentes y recientes del INAMHI y de GEOGLOWS, "Qué hacer" y el interruptor de avisos | Perfil |
| Eco-Datos | "Inundaciones: Atención" (sectores con inundación) y "Lluvia más fuerte registrada" | Inicio |
| Filtro "Inundación" | Los sectores con ese tema | Mapa |

- **Qué pasa:**
  - Una alerta de crecida no es un dato personal, pero está dentro de Perfil, junto a las insignias y la contraseña.
  - Una alerta **vigente** no aparece en Inicio, que es donde se abre la app.
  - Eco-Datos y el mapa no enlazan a las alertas.
- **Dónde podría estar (propuesta):**
  - **Eco-Datos** se vuelve la pantalla del estado del río, con tres bloques en este orden:
    1. **Alertas:** las vigentes del INAMHI (lluvias fuertes por zona) y de GEOGLOWS (crecida por tramo), con "Qué hacer". Si no hay ninguna, una línea: "Sin alertas en los últimos 7 días".
    2. **Sensores:** cuando exista la fuente (D5). Mientras tanto, un bloque honesto: "Pronto: mediciones de sensores". No se inventan valores.
    3. **Lo que documenta el periódico:** los datos editoriales de hoy, con su chip "Dato editorial".
  - **Inicio:** un aviso arriba de todo, solo cuando hay una alerta vigente, que abra Eco-Datos en las alertas.
  - **Mapa:** con el filtro "Inundación", los sectores que cubre una alerta vigente se resaltan.
  - **Perfil:** solo la **preferencia** de avisos en el teléfono, que sí es personal.
- **Nota de arquitectura:** Eco-Datos es de `water_quality` (Cody) y las alertas son de `notifications` (Alberto). Una feature no puede importar a otra (regla 4). Para que Eco-Datos muestre las alertas, `FloodAlert`, su contrato de repositorio y el use case de lectura tienen que pasar a `core/domain/`, como pasó con `ReportCategory`. Es un cambio en `core/` y lo aprueban los tres.

### H4 · Una lección y su trivia viven en pestañas distintas

- **Qué pasa:**
  - Las lecciones están en Inicio → Explora. Al terminar una, "Hacer la trivia" lleva a `/jugar/trivia/:id`, que está en la pestaña **Retos**.
  - El resultado de la trivia vuelve a "Retos" o a "Ver mi perfil", nunca a Explora.
  - La persona empezó en Inicio, terminó en Retos y perdió el lugar en Explora.
- **Además:**
  - Explora solo se abre desde un acceso rápido de Inicio ("Historia viva") y desde las misiones.
  - La ficha del río enlaza "Aprender sobre este río", pero **la ficha del sector no enlaza su lección**, aunque desde `feature/mvp-cierre` cada sector tiene una (14 lecciones).
- **Cambio propuesto:** que la trivia de una lección se abra en la misma rama que la lección (`/inicio/explora/lecciones/:id/trivia`) y que el resultado vuelva a Explora. Las trivias sueltas pueden seguir en Retos. Sumar "Lección de este sector" en la ficha del sector.

### H5 · Nombres que dicen otra cosa

| Nombre en la app | Dónde | Problema | Propuesta |
|---|---|---|---|
| **"Reto diario"** | Tarjeta de Inicio y `MissionCadence.daily` | Es una **misión**, no un reto de la pestaña Retos. La misma tarjeta tiene "Ir a los retos" y "Ver todas las misiones" | "Misión del día" |
| **"Historia viva"** | Acceso rápido de Inicio | Abre una pantalla que se llama "Explora" | "Lecciones" |
| **"Explora"** | Pantalla de lecciones, encabezado de Mapa ("Explora tu territorio") y pilar de la Bienvenida | Tres significados | Reservar "Explora" para una sola cosa |
| **"Historia y Eco-Datos"** | Antetítulo de Explora | Eco-Datos es otra pantalla | "Lecciones" |
| **"Sensores y calidad del agua"** | Título de Eco-Datos | Hoy no hay sensores (D5 sin proveedor) y los datos son editoriales. Los sensores **sí se van a incorporar** | Mantener el título. Sumar el bloque "Sensores · Pronto" y las alertas (H3), para que la pantalla no prometa algo que todavía no muestra |
| **"Cuenca"** | "Mapa de cuencas", "Detalle de cuenca" y `/mapa/cuenca/:id` | Para la mayoría de la gente es "el río" | "Mapa de los ríos" y "Río Malacatos" |
| **"Toca Jugar o Explora"** | Descripción de Insignias | La pestaña ya se llama Retos | "Toca Retos o Lecciones" |

### H6 · Misiones tiene tres entradas y ningún lugar claro

- **Qué pasa:**
  - La pantalla vive en Inicio (`/inicio/misiones`). Se llega desde la tarjeta del día en Inicio y desde "Ver misiones" en Perfil.
  - Si se abre desde Perfil, el regreso dice "Inicio" y cambia de pestaña.
  - Cada misión manda a otra pestaña: lecciones (Inicio), trivias y retos (Retos), reportes (Mapa) y contenido (Mapa).
- **Dónde debería estar:** las misiones son la parte "con objetivo" de las Gotas XP, igual que los retos. Hay dos opciones:
  - una sección **"Misiones"** arriba en la pestaña Retos, con la tarjeta del día en Inicio como atajo;
  - o dejarlas en Inicio y **quitar** el enlace de Perfil.
  Lo que no conviene es tener dos casas.

### H7 · El progreso se repite y le falta lo principal

- **Qué pasa:**
  - La tarjeta del jugador (`PlayerHeroCard`) aparece igual en Inicio y en Perfil.
  - Perfil cuenta trivias, lecciones y misiones, pero **no los retos ni los reportes**, que son la acción central del producto.
  - Las insignias aparecen dos veces: el álbum en Perfil y la pantalla de Insignias.
- **Cambio propuesto:**
  - En Inicio, una versión compacta (alias y Gotas XP). La tarjeta completa, solo en Perfil.
  - Métricas de Perfil: lecciones, retos y reportes (enviados y aprobados).

### H8 · Perfil mezcla progreso, cuenta, seguridad y administración

- **Qué pasa:** en una sola pantalla larga hay:
  - la tarjeta del jugador, las métricas y el álbum de insignias;
  - una lista con insignias, misiones y alertas de crecida;
  - la cuenta: alias, foto, verificación del correo y contraseña;
  - la administración, el aviso de privacidad, cerrar sesión y eliminar la cuenta.
  Para encontrar "Cambiar contraseña" hay que pasar por todo el progreso.
- **Cambio propuesto:**
  - **Perfil:** progreso, insignias y **Mis reportes**.
  - **Perfil → "Cuenta y privacidad"** (pantalla nueva): alias, correo, contraseña, avisos de crecida, privacidad, cerrar sesión y eliminar la cuenta.
  - **Administración:** sigue igual, solo para admin.

### H9 · Inicio repite lo que ya está en la barra

- **Qué pasa:**
  - Inicio muestra una vista previa del mapa, de 220 de alto, que solo lleva a la pestaña Mapa.
  - Tiene un acceso rápido a Retos, que también está en la barra.
  - Lo que sí falta en Inicio: las alertas vigentes (H3) y el estado de "Mis reportes" (H1).
- **Orden propuesto para Inicio:**
  1. Alerta vigente (solo si hay una).
  2. Saludo compacto con las Gotas XP.
  3. Misión del día.
  4. Reportar y Mis reportes (si no van en la barra, H2).
  5. Río destacado.
  6. Accesos: Lecciones y Estado de los ríos.

### H10 · Eco-Datos y las fichas repiten datos sin enlazarse

- **Qué pasa:**
  - Eco-Datos agrega por río datos que también están en cada ficha de sector: el porcentaje de aguas tratadas, la lluvia más fuerte, inundaciones y servicios.
  - Eco-Datos enlaza a la ficha del río, pero **la ficha del río no enlaza a su Eco-Datos**. A Eco-Datos solo se llega desde un acceso rápido de Inicio.
- **Cambio propuesto:** "Estado de este río" en la ficha del río, y que Eco-Datos cite el sector de cada dato con un enlace a su ficha.

### H11 · Idea por explorar: avisos parecidos a un SMS de emergencia

> Esto es un ejemplo de uso que dio el equipo, no una decisión. Sirve para saber qué haría falta si se elige ese camino.

**Qué existe hoy (ADR-0031 y ADR-0032, en `main`):**
- **INAMHI:** el backend ya lee las advertencias oficiales, casi todas de **lluvias fuertes** por región. Solo toma las que cubren alguno de los 11 sectores de Loja con riesgo de inundación. Moderate es "Vigilancia" y Severe o Extreme es "Alerta".
- **GEOGLOWS:** el pronóstico de crecida por tramo de río.
- **Alertas guardadas:** cada alerta se guarda en `alerts/` con sus `sectorIds`, su vigencia, la instrucción del INAMHI y el enlace al boletín.
- **Push:** va a **un solo tema**, `flood-alerts`, y solo desde Severe. Una Moderate se ve en la app, pero no suena.

**Qué falta para que se sienta como un SMS de emergencia:**

| Falta | Hoy | Propuesta |
|---|---|---|
| **Saber la zona** | Un solo aviso para toda Loja. El texto dice qué sectores cubre, pero el aviso no distingue quién vive dónde | Temas por zona: `flood-alerts-sur`, `-centro` y `-norte`. La persona **elige** su zona en la preferencia de avisos; no se usa su ubicación, como pide la privacidad (regla 7). La suscripción vive en el teléfono y el backend no guarda nada. Una alerta se envía al tema de cada zona que tocan sus `sectorIds`. Un tema `flood-alerts-todas` sirve para quien no elige |
| **Que suene y se vea encima de todo** | El backend no fija canal ni prioridad, así que Android lo trata como una notificación común y puede llegar en silencio o agrupada | En Android, un canal "Alertas de crecida" de importancia alta (aparece arriba de la pantalla y suena) y `priority: high` en el mensaje de FCM. Los avisos del reporte (ADR-0034) quedan en otro canal, normal |
| **Que se vea con la app abierta** | Falta el handler `onMessage` (TODOS). Con la app en primer plano, el aviso no aparece | Mostrar el aviso como banner dentro de la app y abrir Eco-Datos en las alertas |
| **Que diga qué pasa y dónde** | El título y el texto salen del titular del INAMHI o del pronóstico | Plantilla corta: **"Lluvias fuertes en tu zona (Norte)"** o **"Posible crecida del Zamora"**, con la vigencia y "Toca para ver qué hacer" |
| **iPhone** | Sin APNs configurado, en iOS no llega nada | Configurar APNs. Para que se salte el modo silencioso, iOS pide `time-sensitive`; las "alertas críticas" necesitan un permiso especial de Apple que no se va a conseguir para esta app |

**El límite que hay que decir en la app:** los SMS de emergencia de verdad (*cell broadcast*) los envían el Estado y las operadoras, no una app. La app puede avisar rápido y con sonido, pero **no reemplaza** esas alertas ni al ECU 911. Ya lo dice el `SafetyDisclaimer` de `feature/mvp-cierre`, y hay que mantenerlo.

**Si se decide hacerlo:** los temas por zona y las plantillas cambian el contrato de `POST /notify/flood-check` y de `config/flood_watch`, así que necesitarían una ADR nueva de Alberto y la aprobación de los tres. El canal de importancia alta y el `onMessage` no cambian contratos; el `onMessage` ya está pendiente en TODOS.

### H12 · Rutas sin salida

- **`/perfil/ranking`:** existe y nada la enlaza (D12). Hay que decidir si se borra o se deja.
- **`/inicio/escanear` y `/inicio/qr-completado`:** "Próximamente", y la primera ocupa el botón central (H2).
- **`/inicio/misiones/:id/recorrido`:** "Próximamente".

---

## 4. Mapa propuesto

Con la opción A de H2. Lo que cambia está marcado con ◆.

```
INICIO
  ◆ alerta vigente (si hay)            → Eco-Datos, en las alertas
  ◆ saludo compacto + Gotas XP
  ◆ Misión del día                     → Misiones
  ◆ Mis reportes (estado del último)   → Mis reportes
    Río destacado                      → Ficha del río
  ◆ Accesos: Lecciones · Eco-Datos
    Lecciones (/inicio/explora) ◆ con su trivia y su resultado dentro
    Eco-Datos · Sensores y calidad del agua (/inicio/calidad-agua)
      ◆ 1. Alertas: INAMHI (lluvias por zona) y pronóstico (crecida por tramo), con "Qué hacer"
      ◆ 2. Sensores: "Pronto" hasta que exista la fuente (D5)
        3. Lo que documenta el periódico (editorial), ◆ con el enlace a cada sector

MAPA
    filtros y panel (sin cambios)
    Ficha del río ◆ + "Estado de este río"
    Ficha del sector ◆ + "Lección de este sector"

◆ [REPORTAR]  (botón central; Escanear vuelve cuando se apruebe D1)
    Nuevo reporte → Confirmación
    Mis reportes → Detalle

RETOS
  ◆ Misiones (sección arriba)
    Retos del río y del periódico, trivias sueltas

PERFIL
    Tarjeta del jugador ◆ métricas: lecciones · retos · reportes
    Insignias
  ◆ Mis reportes
  ◆ Cuenta y privacidad → alias, correo, contraseña, avisos de crecida (activar y elegir la zona), privacidad, salir, eliminar
    Administración (solo admin)
```

---

## 5. Cambios, por orden

Los dueños salen de CONTRIBUTING §2. El dueño de `reports` está en duda: CONTRIBUTING dice Cody y API_CONTRACTS §7 dice Alberto (ver [ANALISIS_INFORMACION_DISPERSA.md](ANALISIS_INFORMACION_DISPERSA.md), E).

**Sin decisión de grupo (cada dueño, cambios chicos):**

| # | Cambio | Dónde | Dueño |
|---|---|---|---|
| 1 | "Mis reportes" en Perfil, con el número de pendientes | `profile_screen.dart` | Alberto |
| 2 | "Lección de este sector" en la ficha del sector | `sector_detail_screen.dart` | Cody |
| 3 | "Estado de este río" en la ficha del río | `river_detail_screen.dart` | Cody |
| 4 | Renombrar "Reto diario" a "Misión del día" y "Historia viva" a "Lecciones"; corregir el antetítulo de Explora y la descripción de Insignias | `home_screen.dart`, `mission_card.dart`, `explore_screen.dart`, `badges_screen.dart` | Josué, Alberto |
| 5 | Eco-Datos: bloque "Sensores · Pronto", sin valores inventados, y el enlace de cada dato a su sector | `eco_data_screen.dart` | Cody |
| 6 | Quitar "Ver misiones" de Perfil o la casa duplicada de Misiones (H6) | `profile_screen.dart` | Alberto, con Josué |

**Con aprobación de los tres (`core/navigation/`):**

| # | Cambio | Dónde | Necesita |
|---|---|---|---|
| 7 | La trivia de una lección se abre en la rama de Inicio y su resultado vuelve a Explora | `app_router.dart`, `app_routes.dart`, `lesson_screen.dart`, `trivia_result_screen.dart` | Josué + los tres |
| 8 | `FloodAlert`, su repositorio y el use case de lectura pasan a `core/domain/`. Eco-Datos muestra las alertas, Inicio el aviso de la vigente y en Perfil queda solo la preferencia | `core/domain/`, `app_router.dart`, `eco_data_screen.dart`, `home_screen.dart`, `flood_alerts_screen.dart` | Alberto y Cody + los tres |
| 9 | Perfil se divide en Perfil y "Cuenta y privacidad" | `app_router.dart`, `profile_screen.dart` | Alberto + los tres |
| 10 | Inicio en el orden de H9; sin la vista previa del mapa ni el acceso a Retos | `home_screen.dart` | Los tres |

**Con ADR o enmienda del estándar:**

| # | Cambio | Necesita |
|---|---|---|
| 11 | Botón central **Reportar** en lugar de Escanear mientras D1 no exista (H2, opción A); las rutas de reportes salen de Mapa | Enmienda E-07 del estándar §8.2 y ADR. Cambian `gdr_bottom_bar.dart`, `app_shell.dart` y `app_router.dart` |
| 12 | Misiones como sección de Retos (H6, si se elige esa opción) | Enmienda del estándar §13 |
| 13 | Decidir si se borra `/perfil/ranking` (D12) | Decisión de D12 |
| 14 | *(Idea, H11)* Avisos tipo SMS: temas por zona elegida, canal de Android de importancia alta, `priority: high` y plantillas | Decidir primero si se quiere. Si se hace, una ADR de Alberto y la aprobación de los tres |
| 15 | Bloque de sensores con datos reales | D5: elegir el proveedor (Cody) |

**Antes de cambiar:** recorrer la app en un teléfono con la lista de H1 a H12 y confirmar cada hallazgo. Este análisis sale del código y no de un uso real.
