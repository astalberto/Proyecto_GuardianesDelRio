# TODOS

> Trabajo diferido con su contexto. Complementa a los documentos que ya existen, no los repite:
> [TRAZABILIDAD.md](TRAZABILIDAD.md) dice **qué requerimiento está hecho y dónde**;
> [PLAN_DE_IMPLEMENTACION.md](PLAN_DE_IMPLEMENTACION.md) dice **cuándo**;
> [Reparto.md](Reparto.md) dice **quién**. Este archivo dice **qué quedó pendiente y por qué**.
>
> Formato: un ítem por H3, ordenados P0 primero dentro de cada sección.
> **Última actualización:** 2026-12-21: en la rama `feature/ui-menos-carga`, menos carga visual y de información (ADR-0042 y E-12 a E-14: Eco-Datos por pestañas y las lecciones en una tabla). Se suman sus revisiones, también la de `learning` por otro integrante, y la escala del gráfico del caudal, vista en el emulador. "Sigue aprendiendo", que se confundía con "Mis reportes", ya quedó corregido. La parte de Perfil de "Otra ronda de UI" queda hecha. Antes, el 2026-12-15: #39, #40 y #41 ya están en `main`, sin las revisiones de sus dueños, que siguen abajo. Antes, en la rama `feature/ui-rios-hoy-y-listas`: los ríos hoy en Inicio y listas compactas (ADR-0041 y E-11). Se suman sus revisiones y "Que cada lección y cada reto digan si ya se terminaron", y se cierra "Quitar 'con una persona adulta'" de Cody. Antes, en la rama `feature/water-quality-caudal-estimado`: un río por tarjeta y alertas de crecida sin backend (ADR-0040), sobre el caudal estimado en Eco-Datos (ADR-0039). Se suman sus revisiones y "Avisar con la app cerrada si el servidor no llega a marzo". El 2026-12-12 se sumaron "Pedir a la UNL acceso a los sensores de HydroMet (D5)", "Los umbrales de crecida podrían avisar de más" y "Accesibilidad: dos contrastes bajos y un dato que se lee dos veces". La revisión de la app ya está en `main` (#38). Además se corrige un dato: el repositorio es público, así que `main` ya se puede proteger y la transcripción del periódico urge más. Las actualizaciones anteriores están en el historial de git.

---

## Lo que sigue (2026-12-12)

El estado del proyecto (qué hay en `main`, las pruebas y la infraestructura) está en [TRAZABILIDAD.md](TRAZABILIDAD.md), «Estado», y el calendario, en [PLAN_DE_IMPLEMENTACION.md](PLAN_DE_IMPLEMENTACION.md) §4 y §5. Esta sección solo dice qué queda abierto y de quién es; el detalle está en cada ítem. Para probar en un teléfono: [guardianes_del_rio/README.md](../guardianes_del_rio/README.md).

### Alberto

- **Alertas de crecida** (ADR-0031 y ADR-0032, en `main` con #29). **Lo primero es encender la vigilancia en `dev`:** recargar el seed, desplegar las reglas y crear el secret `FIREBASE_SERVICE_ACCOUNT_DEV` en GitHub. Hasta entonces no llegan ni las alertas ni el caudal de Eco-Datos. Faltan también la prueba en un teléfono contra `dev` y la aprobación de los tres. Ver "Alertas de crecida: probar y cerrar".
- **Cierre del MVP** (#32): encender la foto en `dev` y poner `PUSH_TOPIC_SECRET`. Ver "Encender la foto de los reportes en `dev`" y "Aviso por push del cambio de estado de un reporte: cerrar".
- **Recorrido en un teléfono:** el panel de admin, la moderación y las Gotas XP informativas, contra `dev`. Ver "Recorrido del panel de administración en un teléfono".
- **Validación de lecciones en `POST /events`** (en `main` desde #36): antes de correrla contra `dev`, recargar el seed de `dev` (ver "Desplegar la API en Render"). Lo que queda, puntuar la trivia, espera a D6. Ver "Puntuar la trivia en el servidor".
- **Niveles del río** (ADR-0036, en `main` desde #33): revisar la escalera, el tope de 100 y las insignias de hito. Ver "Niveles del río: probar y cerrar".
- `pointsRule` y los valores finales de D6. El tope diario ya tiene propuesta (ADR-0036). Ver "Topes anti-farming".
- Borrar del teléfono lo que deja una cuenta eliminada.
- Limitar la frecuencia de llamadas a la API.
- Resumen al vincular un invitado y qué hacer con los anónimos huérfanos (P3).
- Correos de la cuenta en español. Lo puede hacer otro integrante.
- Revisar lo que #38 cambió en sus módulos: `alias.propose()` (backend), `PushPreferencesSource` en `notifications` y `LoginViewModel` en `auth`.
- Revisar el caudal estimado en el backend (ADR-0039, en `main` con #39): `flood_watch.py`, `firestore_flows.py` y la regla de `riverFlows/`. Con ADR-0040, el texto nuevo del push (`message_for` y `zone_message_for`): el río, el peligro, el pico y su hora.
- Revisar la enmienda E-10 del estándar (el carrusel de ríos y la escala de peligro), como responsable del sistema de diseño.
- Revisar la enmienda E-11 (ADR-0041, en `main` con #40 y #41), como responsable del sistema de diseño: la fila con detalle de `GdrNavList`, que reemplaza la retícula de Retos de E-04, y el chip de la cabecera, que dice "Gotas XP" o "XP" según quepa.
- Revisar las enmiendas E-12 a E-14 y Perfil (ADR-0042, rama `feature/ui-menos-carga`): el saludo compacto de Inicio (`PlayerHeroCard.compact`), las 3 insignias en filas (`badgeNavItem`), que "Ver niveles" ya no esté en la lista de Perfil; en Eco-Datos, los filtros segmentados como pestañas, las pastillas de tramo y las filas del periódico que se abren; y la tabla de lecciones, un patrón nuevo.

### Cody

- Desplegar la API en Render.
- El CI y `CODEOWNERS`. Ver "Esquema ejecutable del contenido y primera puerta de CI".
- Revisar las Gotas XP informativas en `rivers` y `water_quality` (#25).
- Revisar la foto del reporte y la capa de reportes aprobados del mapa (#32).
- Revisar los consejos de cuidado que cambió ADR-0041 (#40 y #41): ya no queda "con una persona adulta" (E-02) en la app ni en el seed. Son tres de `sector_overlay.json` y los textos de las fichas del río y del sector.
- `rivers` y `species` como colecciones.
- Revisar las fotos de los ríos (ADR-0033, #31) y fotografiar el Zamora en Loja. Ver "Fotos del Zamora en Loja".
- Revisar lo que #38 cambió en sus módulos: `ReportLocalSource` en `reports` y "Del periódico" de la ficha del sector en `rivers`.
- Revisar el caudal estimado en `water_quality` y `flow_reaches.json` en el exportador (ADR-0039, #39). Con ADR-0040: el carrusel de ríos, la escala de peligro y que el caudal pasó a `core/data/flows/`.
- Revisar "Los ríos hoy" (`RiversTodayCard`, su use case y su ViewModel) y el orden nuevo de Eco-Datos (ADR-0041, #40 y #41).
- Revisar lo que ADR-0042 (rama `feature/ui-menos-carga`) cambió en sus módulos: el título "Cómo están los ríos", la tarjeta del tramo más corta, los sensores plegados y, con E-13, las pestañas Caudal, Alertas y Periódico, un tramo a la vez y las filas del periódico que se abren, en Eco-Datos; y en las fichas, las 3 secciones del sector y el orden del río.
- **El gráfico de los 3 días se ve casi vacío** cuando el caudal está muy por debajo de la vigilancia (visto en el emulador, TRAZABILIDAD §8.21): la escala llega siempre a ese nivel (E-09), y la línea queda pegada al piso. Decidir si la escala llega al nivel solo cuando el máximo se le acerca, sin que una subida pequeña parezca una crecida.

### Josué

- **Caudal estimado en Eco-Datos** (ADR-0039 y ADR-0040, en `main` con #39): espera la revisión de Cody, de Alberto y de los tres. El estado está en [TRAZABILIDAD.md](TRAZABILIDAD.md), «Estado».
- **Los ríos hoy y listas compactas** (ADR-0041 y E-11, en `main` con #40 y #41): falta que lo revisen Cody, Alberto y los tres, y probarlo en un teléfono.
- **Menos carga visual** (ADR-0042 y E-12 a E-14, rama `feature/ui-menos-carga`): abrir el PR, que lo revisen Cody, Alberto y los tres, y probarlo en un teléfono.
- **Que otro integrante revise `learning`** en la rama `feature/ui-menos-carga`: la tabla de lecciones (`LessonTable`) y "Sigue aprendiendo" (`KeepLearningCard`), de E-14. Los hizo Josué, que es el dueño del módulo.
- **Otra ronda de UI, si se quiere:** el saludo al invitado ("¡Hola, Anónimo!") y mostrarle qué gana con una cuenta. Quedó fuera de ADR-0041. Lo siguiente que puede lograr en Perfil ya está, con ADR-0042.
- **Avisar con la app cerrada si el servidor no llega a marzo** (ADR-0040): en el modo local, la crecida pronosticada solo se ve con la app abierta. Si el modo servidor, con su push, no está en `dev` antes de la temporada de lluvias, se reconsidera una notificación del teléfono (`workmanager` o `flutter_local_notifications`), con su ADR.
- **Pedir a la UNL acceso a los sensores de HydroMet** (D5, con Cody): el borrador está listo; falta que lo revisen los tres y enviarlo.
- **Retos ambientales** (ADR-0038, en `main` desde #37): recargar `dev` y probarlos en un teléfono. Ver "Retos ambientales: revisar y cerrar".
- Revisar los juegos deshabilitados y las 7 lecciones nuevas (#32).
- Las tres dificultades por sector (Sprint 8).
- Repetir el recorrido en un Android de gama básica y a 360 de ancho.

### Los tres

- **Proteger `main`.** El repositorio ya es público (comprobado el 2026-12-12), así que GitHub permite reglas de rama en el plan gratuito: falta activarlas. Las claves viejas siguen en el historial, pero se rotaron el 2026-11-23 (ADR-0013).
- **Aprobar lo pendiente.** Esta es la única lista; el estado de cada ADR está en [adr/README.md](adr/README.md).
  - ADR-0009, ADR-0011 a ADR-0013, ADR-0015 a ADR-0018, ADR-0019 (falta Cody y Alberto), ADR-0020 a ADR-0025 y ADR-0028 a ADR-0042. La 0037 (reorganización de la información de la app) se integró sin aprobación (#34) y toca módulos de los tres; lo mismo la 0039 y la 0040 (#39) y la 0041 (#40 y #41). La 0038 (retos ambientales y fuentes oficiales) toca el exportador de Cody y `core/theme/app_icons.dart`. La 0039 (caudal estimado) toca `water_quality` y el exportador de Cody, `flood_watch` de Alberto y `core/`. La 0040 (un río por tarjeta y alertas sin backend) toca `water_quality`, el texto del push de `flood_watch` y `core/`, adonde pasa el caudal. La 0041 (los ríos hoy y listas compactas) toca `water_quality`, `home`, los módulos de Josué y `core/`, y cambia el orden de Eco-Datos de la 0037. La 0042 (menos carga visual) toca `water_quality`, `rivers`, `profile`, `home` y `core/`, y cambia el "Qué hacer" de cada alerta de la 0040;
  - los contratos de F0.4 y del MVP (API_CONTRACTS §2.1) y las propuestas de API_CONTRACTS, DATA_MODEL y SECURITY, con las reglas de `progress/{uid}`, `reports`, `publicReports` y `riverFlows`, `flowSaved` en `POST /notify/flood-check` (ADR-0039), `RiverFlowRepository` en `core/` y `ForecastFloodAlertRepository` (ADR-0040), los 422 nuevos de `POST /events` para las lecciones (`unknown_lesson`, `unknown_question` e `invalid_payload`, #36) y las formas de los retos ambientales y de `source` con `externalId` (DATA_MODEL, ADR-0038);
  - las enmiendas E-01 y E-03 a E-14 del estándar (E-07: Reportar en el centro de la barra, ADR-0037; E-08: métricas que se apilan con el texto grande, #38; E-09: la tarjeta y el gráfico del caudal, ADR-0039; E-10: un río por tarjeta y la escala de peligro, ADR-0040; E-11: listas compactas con detalle, los ríos hoy y el avance, ADR-0041; E-12: menos carga, lo repetido una vez y el detalle plegado, E-13: Eco-Datos por pestañas, y E-14: la tabla de lecciones y "Sigue aprendiendo", las tres de ADR-0042), y los cambios de `core/`: `GdrRow` y `SignInAsGuestUseCase.hasSession` (#38), y `GdrScreen`, `AppColors.threshold`, `formatters.dart`, las alertas (con `floodDanger` y las del modo local) y `core/data/flows/` (#39), y `GdrNavList` y `BrandHeader` (#40 y #41), y `FloodSafetyBox`, `FloodAlertsBlock` filtrado por río, `PlayerHeroCard.compact`, `badgeNavItem`, `PlayerProgress.nextBadges` y la ranura `keepLearning` del router (ADR-0042). Si se acepta E-03 (Retos), hay que cambiar "Jugar" por "Retos" en D2 (plan §3), el estándar §8.2 y ARCHITECTURE §2.3.
- La revisión docente de las lecciones, las trivias y los retos.
- **Que cada lección y cada reto digan si ya se terminaron** (ADR-0041, desviación 92): es lo que más ayudaría a los jóvenes a seguir su avance, y permitiría contarlo por zona ("2 de 4"). El progreso solo trae conteos, así que el backend y el modo local tendrían que devolver qué se terminó (`refs` ya lo guarda en el servidor). Cambia el contrato del progreso: lo aprueban los tres.
- **Decidir si se redacta el nombre de la persona menor en la transcripción del periódico.** Urge, porque el repositorio ya es público.
- La cirugía de los documentos de contenido y ADR-0014.
- **Ordenar la documentación** (pasos 10 a 15 de [ANALISIS_INFORMACION_DISPERSA.md](ANALISIS_INFORMACION_DISPERSA.md); los pasos 1 a 9 ya se aplicaron):
  - decidir quién es el dueño de `reports`: CONTRIBUTING §2 dice Cody y API_CONTRACTS §7 y ADR-0025 dicen Alberto; y quién es el de `admin` y `home`, que no tienen dueño en CONTRIBUTING §2. Después, que README, Reparto y API_CONTRACTS §7 enlacen a CONTRIBUTING §2 en vez de repetir la tabla;
  - mover el material fuente a `docs/fuentes/`, con nombres sin espacios ni tildes (el periódico, la transcripción, `estructura_de_la_app.md` y los requerimientos);
  - archivar `docs/ui-refinamiento/` en `docs/archivo/` y decidir qué pasa con `docs/designs/` (llevarla a ADR-0014 o borrarla);
  - escribir los README de `auth`, `home`, `map`, `profile` y `rivers`;
  - vaciar "Completed" de este archivo: lo cerrado queda en TRAZABILIDAD y en git.

---

## Contenido y modelo de datos

### Las tres dificultades por sector (Sprint 8)

**What:** Con las 14 lecciones ya escritas (una por sector, más la de inundaciones), sumar las tres dificultades por sector que pide el Sprint 8.

**Why:** Desde el 2026-12-04 (commit `9eb9fee`) los 13 sectores tienen lección, trivia y misión. Falta la progresión por dificultad.

**Context:**
- Las 7 lecciones nuevas (A1, A4, B1, C2, C3, C4 y C5) esperan la revisión docente, igual que las 4 del 2026-12-03.
- Sus misiones dan 100 Gotas XP, un valor provisional de D6.
- Recargar `dev` con el seed de la rama.
- Mismos cuidados al escribir: citar solo párrafos, sin "Av.", "desde un lugar seguro" (E-02).

**Effort:** M
**Priority:** P2
**Depends on:** la revisión docente de las lecciones nuevas

### Retos ambientales: revisar y cerrar (ADR-0038)

**What:** Cerrar los tres retos de ADR-0038, en `main` desde #37: "Destapa el puente", "Antes de que llegue al río" y "Ribera viva".

**Why:** Ya se juegan de punta a punta en las pruebas y en capturas a 360 de ancho con el texto al 130 % (TRAZABILIDAD §8.16). Faltan la revisión, el contenido en `dev` y el teléfono.

**Context:**
- **Aprobación:** ADR-0038 sigue en "Los tres": Cody revisa `export_app_content.py` (validaciones de los tres `play` y del registro de fuentes), y los tres, `core/theme/app_icons.dart` (íconos nuevos) y la ADR.
- **Recargar `dev`** con el seed nuevo (`SCHEMA_VERSION` 4). Hasta entonces, la app con Firebase usa el contenido empaquetado y el backend da 422 `unknown_activity` a los retos nuevos (ver "Desplegar la API en Render").
- **Revisión docente** de los textos de los tres retos.
- **Datos que hay que vigilar:**
  - **Cifras del INEC:** salen de la encuesta de 2014. Son dos: 83 de cada 100 hogares botaban las medicinas con el resto de la basura, y 78 de cada 100 de los que botaron pilas las mezclaron con la basura común. Hay una de 2024 en ecuadorencifras.gob.ec, pero no se verificó su texto. Si trae las mismas preguntas, cambiar la entrada `inec-hogares-2014` del registro y su `checked`.
  - **Puntos de recolección en Loja:** no se verificaron los de pilas ni los de medicinas vencidas, así que el reto dice "a un punto de recolección", sin nombrar ninguno. Si el municipio o el ARCSA publican una lista en un sitio `gob.ec`, se puede sumar al registro.
- **Teléfono:** recorrer los tres retos, sobre todo "Destapa el puente" (el único con tiempo y movimiento) en un Android de gama básica. También probar "Ver la fuente", que abre el PDF de FAOLEX y la página del INEC.

**Effort:** S
**Priority:** P1
**Depends on:** recargar `dev`

### Fotos del Zamora en Loja

**What:** Sumar de 2 a 4 fotos del río Zamora en su tramo de Loja a `photos[]` en `firebase/seeds/app/rivers.json`. Pueden ser, por ejemplo, de Zamora Huayco, de la confluencia con el Malacatos o del norte de la ciudad.

**Why:** El Malacatos y el Jipiro ya tienen fotos en su ficha y en Inicio (ADR-0033), y el Zamora, que es el río más caudaloso del valle, se ve sin ninguna.

**Context:** El 2026-12-04 no había ninguna foto libre del Zamora en Loja:
- la categoría de Commons es de Zamora-Chinchipe, río abajo;
- las de Flickr tituladas "Rio Zamora" (CC BY-SA 2.0) muestran un río ancho entre selva;
- las de la UTPL son CC BY-NC-SA.

Hay dos salidas:
- **Fotos propias del equipo**, publicadas como CC BY 4.0 con crédito "Equipo Guardianes del Río": sin personas identificables, desde un lugar seguro y sin nadie dentro del río.
- **Un permiso por escrito de la UTPL** para sus fotos.

Cada foto va como `img_rio_zamora_<n>.webp` (1440 px, sin EXIF, ≤ 350 KB); después se corre `export_app_content.py`, y el validador revisa la licencia y el peso.

**Effort:** S
**Priority:** P2
**Depends on:** Que alguien del equipo pueda ir a tomarlas

### `rivers` y `species` como colecciones de primer nivel

**What:** Decidir si vuelven al modelo o se quedan fuera de la v1.

**Why:** `DATA_MODEL.md` §1 las define, pero el seed no las escribe: los sectores traen `rivers[]` como arreglo de slugs y `species[]` embebidas sin id. `API_CONTRACTS.md:40-41` declara `getSectors(String riverId)` y `getSpecies(List<String> ids)`, dos firmas que hoy no se pueden implementar.

**Context:** Dueño: Cody (`features/rivers`). Si quiere fichas de río navegables, `rivers` vuelve como colección de 3 documentos editoriales — **no** como padre de `sectors`, porque un sector toca varios ríos. Las especies se pueden extraer más adelante si hace falta reutilizarlas entre sectores.

**Effort:** S
**Priority:** P2
**Depends on:** La cirugía de `DATA_MODEL.md`

---

## Backend y CI

### Esquema ejecutable del contenido y primera puerta de CI

**What:** `firebase/seeds/schema/content-model.schema.json` + `jsonschema` enganchado en `validate()` + `.github/workflows/content.yml`.

**Why:** Los documentos de arquitectura y los datos cargados divergieron una vez sin que nadie lo notara. Un documento reescrito es una promesa; una build roja es un hecho.

**Context:** Es el PR 1 de la revisión de ingeniería, 6 archivos y una aprobación. Decisiones ya tomadas: **un** archivo de esquema con `$defs` (no cuatro: el `$ref` entre archivos exige un `referencing.Registry` en python-jsonschema); los esquemas validan la salida de `build_documents()`, no los archivos crudos; `additionalProperties: false` para que un typo como `zoneld` rompa el build; `dataQuality` declarado opcional (desde 2026-11-19 `--include-review` ya no existe y lo que se sube tiene la forma de la app, ADR-0021: el esquema debería validar esa forma). **No** agregar `--check`: `--dry-run` ya valida sin credenciales ni red (`get_client` solo se alcanza después de su `return`); solo hay que volver `--project` opcional fuera de la ruta de escritura. El job instala `jsonschema` y nada más — la validación nunca importa `firebase_admin`, cuyos imports son perezosos. `.github/workflows/` lo lidera Cody según `PROJECT_STRUCTURE.md:146-148`.

**Al hacerlo:** sumar a `backend/tests/test_seed_validation.py` las tres pruebas que rompen el esquema; el archivo ya cubre el resto de `validate()` (2026-11-19).

**Effort:** M
**Priority:** P1
**Depends on:** None

### Desplegar la API en Render

**What:** Crear el servicio de Render con `backend/Dockerfile`, sus variables (`FIREBASE_PROJECT_ID`, la service account como secreto, Cloudinary) y el chequeo de salud en `/healthz`.

**Why:** El modo servidor de la app necesita una URL pública. Hoy la API solo corre en una computadora, contra el Emulator Suite.

**Context:** TESTING_DEPLOYMENT §4. El arranque en frío (30–60 s) ya lo cubre la cola de eventos: lo que no llega queda pendiente y se reintenta. `dev` ya tiene `config/gamification` (recargado el 2026-12-03). `PHOTO_UPLOADS_ENABLED` se queda en `false` (D9).

**Primero el seed, después el backend (2026-12-05):** desde la rama `feature/gamification-validar-refid-lecciones`, `POST /events` rechaza una lección que no está en `lessons/`. `dev` tiene el seed de antes de #32 (7 lecciones): si ese backend corre contra `dev` (en Render o con `uvicorn` local) y la app usa el contenido empaquetado (14 lecciones), los eventos de las 7 nuevas dan 422 `unknown_lesson` y la cola los descarta. Hay que recargar el seed de `dev` antes, y lo mismo con cada lección nueva. Si el backend ya estaba corriendo, las lecciones nuevas tardan hasta 1 hora en contar (la caché del catálogo); reiniciarlo las toma enseguida.

Lo mismo pasa con los retos: `POST /events` rechaza un `game_completed` de una actividad que no está en `games/` (422 `unknown_activity`). Los tres retos de ADR-0038 necesitan el seed con `SCHEMA_VERSION` 4 en `dev` antes de jugarlos contra ese backend.

**Effort:** S
**Priority:** P1
**Depends on:** cuenta de Render

### Alertas de crecida: probar y cerrar (ADR-0031 y ADR-0032)

**What:** Las alertas de crecida con el pronóstico de GEOGLOWS y las advertencias oficiales del INAMHI están en `main` (#29): el backend, la regla de `alerts/`, el seed `config/flood_watch`, el cron y la pantalla de avisos (hoy `/perfil/cuenta/avisos`, ADR-0037). Falta:
- **encender la vigilancia en `dev`, que es lo primero.** Hasta entonces no llegan ni las alertas ni el caudal de Eco-Datos (ADR-0039). Son tres pasos:
  - recargar el seed: `dev` se recargó antes de #29 y no tiene los tramos (`config/flood_watch`). Sin ellos, el cron termina en verde sin hacer nada;
  - desplegar las reglas (`alerts/` y, cuando se integre, `riverFlows/`);
  - crear el secret `FIREBASE_SERVICE_ACCOUNT_DEV` (y, cuando exista Render, `CRON_KEY`) en GitHub. Sin él, el cron solo simula la pasada;
- probarlas en un teléfono contra `dev`;
- conseguir la aprobación de los tres.

**Why:** RF-10 pide alertas de lluvias intensas o crecidas, y la temporada crítica es de marzo a mayo.

**Context:** Dueño: Alberto. Pendientes:
- el push en iOS necesita APNs, que requiere cuenta de Apple;
- revisar los umbrales (2 y 5 años de periodo de retorno, provisionales) antes de la temporada de marzo a mayo: ver "Los umbrales de crecida podrían avisar de más";
- **el cron falla a veces:** de 69 corridas entre el 4 y el 12 de diciembre fallaron 10, 4 de ellas seguidas el día 9 (unas 12 horas sin una pasada buena). Fallaron al simular, es decir, GEOGLOWS o el INAMHI no respondieron bien; para saber cuál, hay que abrir el registro con una cuenta de GitHub. Evaluar un reintento dentro de la misma corrida;
- **sin `config/flood_watch`, el cron termina en verde:** `flood_check.py` trata igual que falte la configuración y que la vigilancia esté apagada a propósito. Si falta, debería dejar el job en rojo;
- **decir cuándo fue la última revisión:** "Sin alertas en los últimos 7 días" se lee igual si todo está tranquilo o si el cron está caído. Con `riverFlows/{tramo}.updatedAt` (ADR-0039), el bloque de alertas ya podría decir cuándo se revisó por última vez;
- el workflow vive en `.github/workflows/`, que lidera Cody (PROJECT_STRUCTURE), así que hay que avisarle;
- *(hecho en la rama `feature/app-informacion-reorganizada`, ADR-0037: el aviso con la app abierta escucha `onMessage`, el canal `flood_alerts` es de importancia alta y hay temas por zona; falta probarlo en un teléfono, ver "Reorganización de la información: probar en un teléfono")*
- **retención de `alerts/`:** nada borra las alertas viejas. Purgar las de `expiresAt` de más de 30 días en `flood_check.py`, o documentar la retención;
- **workflow:** fijar las actions por SHA y las dependencias con un lock, porque el job maneja la service account. GitHub apaga los `schedule` tras 60 días sin actividad en repos públicos: revisarlo antes de marzo.

- *(ADR-0032)* **Advertencias del INAMHI:** un `Cancel` del feed CAP no apaga la alerta ya creada (queda hasta su `expires`); *(hecho el 2026-12-04, commit `1ac39fc`: la tarjeta abre el boletín con `OpenExternalLinkUseCase`)*; evaluar verificar la firma XMLDSig de los mensajes; revisar con la temporada si `pushMinSeverity: Severe` suena demasiado o muy poco.

HydroMet (UNL) y CKAN quedaron descartados: no se usan. El ECU 911 y la Secretaría de Gestión de Riesgos no tienen una fuente legible por máquina (ADR-0032).

**Effort:** S
**Priority:** P1
**Depends on:** aprobar ADR-0031 y ADR-0032

### Los umbrales de crecida podrían avisar de más (ADR-0031)

**What:** Comprobar si los umbrales de `config/flood_watch` (el caudal de una crecida de cada 2 y de cada 5 años) están en la misma escala que el pronóstico con el que se comparan.

**Why:** Los umbrales salen de la simulación histórica de GEOGLOWS, y las alertas los comparan con su pronóstico. Si el pronóstico sale más alto que la simulación, la app avisa antes de tiempo, y un aviso que falla muchas veces deja de creerse.

**Context:** El 2026-12-12 se compararon 3 de los 5 tramos en los mismos 154 días (del 1 de julio al 12 de diciembre de 2026). El pronóstico guardado salió 1.59 veces más alto que la simulación en `malacatos-centro`, 1.40 en `zamora-norte` y 1.62 en `jipiro`.
- **Es una señal, no una medida:** se comparó el promedio del pronóstico, y las alertas usan la mediana, que suele ser menor. Además falta la temporada de marzo a mayo, que es la que importa.
- **Opciones:** calcular los umbrales con pronósticos guardados en vez de la simulación, subirlos, o compararlos con caudales medidos, si la UNL da acceso a sus sensores.
- Cambiarlos es editar `firebase/seeds/app/flood_watch.json`, correr `export_app_content.py` y recargar `dev`. La app y las alertas usan los mismos.

**Effort:** M
**Priority:** P2, antes de marzo
**Depends on:** None

### Reorganización de la información: probar en un teléfono (ADR-0037)

**What:** Recorrer en el Pixel 8 la rama `feature/app-informacion-reorganizada`:
- la barra con Reportar en el centro, a 360 de ancho y con el texto al 130 %;
- con la app abierta, el aviso de crecida ("Ver qué hacer") y el del reporte ("Ver mis reportes");
- con la app cerrada, que el aviso de crecida suene en el canal `flood_alerts` de importancia alta y que tocarlo abra su pantalla;
- elegir una zona y recibir solo el aviso de esa zona (el de toda Loja llega a quien no eligió).

**Why:** Se aplicó sin la aprobación de los dueños y solo con pruebas automáticas: el canal de Android y FCM no se pueden probar en `flutter test`.

**Context:** Dueño: Alberto. Pendientes que no entran aquí:
- el push en iOS sigue sin APNs;
- el cambio 15 del análisis (valores de sensores reales en Eco-Datos) espera la fuente de datos (D5): hasta entonces el bloque dice quién mide los ríos y enlaza a HydroMet (ADR-0039).

**Effort:** S
**Priority:** P1
**Depends on:** aprobar ADR-0037 y E-07

### Encender la foto de los reportes en `dev`

**What:** Poner `CLOUDINARY_API_SECRET` y `CLOUDINARY_UPLOAD_PRESET` en `backend/.env` (y en Render), crear en Cloudinary el *upload preset* firmado con límite de tamaño, y encender `PHOTO_UPLOADS_ENABLED=true`. Después, recorrerlo en el Pixel 8: reportar con foto, verla en el panel de admin, borrar el reporte y "Eliminar mi cuenta".

**Why:** El código está (commit `2ef846c`), pero apagado por defecto (ADR-0023, D9).

**Context:** Dueño: Alberto, con la revisión de Cody. Con las fotos apagadas, la app envía el reporte sin foto. Falta también una prueba de `CloudinaryPhotoStore` contra la API real.

**Effort:** S
**Priority:** P1
**Depends on:** None

### Aviso por push del cambio de estado de un reporte: cerrar

**What:**
- Poner `PUSH_TOPIC_SECRET` en `backend/.env` y en Render.
- *(hecho en la rama `feature/app-informacion-reorganizada`, ADR-0037: el aviso con la app abierta ofrece "Ver mis reportes")*
- Agregar una prueba contra el emulador de `delete_all` con `publicReports`.
- Recorrerlo en un teléfono.

**Why:** ADR-0034 (commit `3c473a8`): sin el secret no hay tema por cuenta y no llega el aviso. Android no muestra la notificación con la app en primer plano.

**Effort:** S
**Priority:** P1
**Depends on:** aprobar ADR-0034 y ADR-0035

### Limitar la frecuencia de llamadas a la API

**What:** Un límite por usuario en `POST /events`, `POST /reports/new` y `POST /reports/upload-signature`.

**Why:** SECURITY §5 lo pide. Un cliente alterado puede llamar sin parar y gastar la cuota diaria de Firestore del proyecto (cada evento lee 2 documentos y escribe 2 o 3; cada reporte nuevo lee el sector y escribe uno, y como el `id` lo elige la app, un cliente puede crear tantos como quiera).

**Context:** En Render gratis hay un solo proceso, así que un límite en memoria alcanza al principio; no hace falta infraestructura nueva.

**Effort:** S
**Priority:** P2
**Depends on:** Desplegar la API

### El test de eventos concurrentes falla a veces contra el emulador

**What:** Que `test_concurrent_events_of_one_user_add_up` (`backend/tests/test_emulator.py`) pase siempre, o explicar por qué no puede.

**Why:** El 2026-11-22 falló una de dos veces, también corrido solo y sin los cambios de reportes: `ValueError: Failed to commit transaction in 5 attempts`. Volvió a fallar una de dos veces el 2026-11-24, en la rama de cuentas. El 2026-12-03 falló **siempre** (4 de 4), también con una copia del `backend/` de `main`: ya no es solo intermitente en esta máquina. El 2026-12-05 pasó en una corrida, en la rama `feature/gamification-validar-refid-lecciones` (7 de 7 en `test_emulator.py`); una corrida no alcanza para darla por arreglada. El 2026-12-12 falló 4 de 6 veces en la rama `feature/water-quality-caudal-estimado` y 3 de 6 con una copia limpia de `main`. Una prueba que falla al azar deja de creerse, y esta es la que cuida que dos eventos simultáneos no se pisen.

**Context:** Varios eventos del mismo usuario en paralelo compiten por `progress/{uid}` en una transacción. El cliente de Python reintenta 5 veces por defecto; con muchos hilos contra el emulador, puede no alcanzar. Opciones: subir `max_attempts` en `FirestoreProgressStore.submit`, o bajar la concurrencia de la prueba a lo que la app hace de verdad (la cola envía de a uno).

**Effort:** S
**Priority:** P2
**Depends on:** None


### Automatizar el recorrido de punta a punta contra los emuladores

**What:** Un `integration_test` de Flutter que recorra invitado → contenido de Firestore → trivia procesada y repetida, contra los emuladores de Auth y Firestore y un `uvicorn` local, lanzado por un script.

**Why:** Hoy ese recorrido es manual (adb en el emulador de Android, TRAZABILIDAD §8.4). Un cambio en la sesión, la API, la cola o el listener de progreso solo se detecta si alguien repite la prueba a mano.

**Context:** Necesita un emulador de Android en el CI de Cody, que en GitHub es lento. Empezar por un script local que levante los emuladores, siembre con `seed_firestore.py --emulator`, inicie `uvicorn` y corra `flutter test integration_test`. Decisión D15 de la revisión de ingeniería del 2026-11-19.

**Effort:** M
**Priority:** P2
**Depends on:** que la rama de cimientos esté en `main` y el CI de Cody

---

## Administración (ADR-0029)

### Que el seed no deshaga lo que cambió el admin

**What:** Que `seed_firestore.py` conserve `activities[].enabled` y las preguntas editadas, o avise antes de pisarlas.

**Why:** El seed escribe `lessons/` y `games/` con `set()`: recargarlo vuelve a habilitar todos los juegos y devuelve las preguntas a su texto original sin decir nada.

**Context:** Opciones: leer `enabled` antes de escribir y conservarlo; o que las ediciones del admin vayan a `firebase/seeds/` por PR, para que el seed siga siendo la fuente de verdad del contenido revisado por un docente (plan §2.2). La segunda es más coherente con la revisión docente.

**Effort:** S
**Priority:** P2
**Depends on:** None

### Recorrido del panel de administración en un teléfono

**What:** Probar `/perfil/admin` en un Android por USB contra los emuladores y la API: entrar con un admin, eliminar un reporte y una cuenta, editar una pregunta y deshabilitar un juego; y comprobar que una cuenta normal no ve el acceso.

**Why:** Hoy está probado con tests de widgets (360 de ancho, texto al 130 %) y contra los emuladores desde Python, pero no en un teléfono.

**Context:** El primer admin se crea a mano (README de `features/admin`). La forma de probar en un teléfono por USB está en [guardianes_del_rio/README.md](../guardianes_del_rio/README.md). Anotar el resultado en TRAZABILIDAD §8.

**Alcance (2026-12-03):** suma lo que entró después y tampoco se probó en un teléfono. Conviene hacerlo contra `dev`, donde ya hay una cuenta admin.
- **Moderación (#24):** cambiar el estado de un reporte y ver que la persona que lo envió recibe sus Gotas XP al aprobarlo. Para que el token traiga el rol, hay que cerrar sesión y volver a entrar.
- **Gotas XP informativas (#25):** Inicio suma una vez al día, y un sector o Eco-Datos suma solo la primera vez.
- **Reportes en un teléfono físico:** enviar uno, sin red y con red, y verlo en "Mis reportes". Hasta ahora solo se probó en el emulador (§8.7).

**Effort:** S
**Priority:** P1
**Depends on:** None

---

## Gamificación y contratos de eventos

### Revisar las Gotas XP informativas en `rivers` y `water_quality`

**What:** Que Cody revise las marcas `priority: high` y `ecoPriority: high` de los seeds y la emisión de `content_viewed` en `rivers_providers.dart` y en `EcoDataViewModel`.

**Why:** Entraron con #25 en módulos de Cody, sin su revisión (CONTRIBUTING: un módulo ajeno se toca con la revisión de su dueño).

**Context:** Hoy dan Gotas XP la primera vez que se consultan los 3 ríos, los 13 sectores y el Eco-Datos de los 3 ríos: 19 contenidos en `config/gamification.contentRewards`. Cambiar qué contenido cuenta es cambiar la marca en el seed, correr `export_app_content.py` y recargar `dev`. Ver [ADR-0027](adr/0027-gotas-xp-por-actividad-informativa.md), "Implementación".

**Effort:** S
**Priority:** P2
**Depends on:** nada

### `pointsRule` alimenta el motor de puntos y no existe en ningún documento

**What:** Sacar `pointsRule` del documento de juego y llevarlo a configuración del backend.

**Why:** `API_CONTRACTS.md:136` dice que el backend aplica la `pointsRule` del juego con topes. Ese campo existe en **cero** documentos del seed. El motor de puntos, tal como está documentado, no tiene entrada.

**Context:** Coherente con la decisión D6 del plan: los valores, topes y niveles de las Gotas XP son datos de configuración y nunca se hardcodean en la app. El entity `Game` del cliente ya documenta correctamente que `pointsRule` no llega al cliente, así que el cambio es solo en el documento y en el backend.

**Effort:** S
**Priority:** P1
**Depends on:** El `refId` a nivel actividad

### Puntuar la trivia en el servidor

**What:** Que `POST /events` calcule el puntaje de `quiz_completed` con las respuestas que ya valida y el `correctIndex` de `lessons/{id}/questions`, cuando las reglas lo usen.

**Why:** Hoy las reglas dan puntos fijos por tipo: una trivia suma lo mismo con todas bien que con todas mal, así que el puntaje todavía no importa. Cuando D6 dé puntos por acierto, el servidor tiene que calcularlo sin creerle a la app (regla 5).

**Context:** Desde el 2026-12-05 (rama `feature/gamification-validar-refid-lecciones`) el backend valida la lección, las preguntas y `selectedIndex`, y guarda en `progress_events/{id}.payload` solo `{answers: [{questionId, selectedIndex}]}` (API_CONTRACTS §3.4). El catálogo de `FirestoreProgressStore.lesson_catalog()` guarda solo el número de opciones de cada pregunta: para puntuar hace falta también `correctIndex`. **Falta decidir** si se exigen todas las preguntas de la lección (hoy basta un subconjunto; la app manda todas) o se puntúa en proporción. Los dos motores cambian juntos, con casos en `progress_cases.json` (ADR-0022).

**Effort:** S
**Priority:** P2
**Depends on:** D6 y `pointsRule` (ver "`pointsRule` alimenta el motor de puntos y no existe en ningún documento")


### Niveles del río: probar y cerrar (ADR-0036)

**What:**
- Recorrer en un teléfono: la tarjeta de Inicio con "Ver niveles", la pantalla `/perfil/niveles` y la hoja "¡Subiste de nivel!", en el modo local y contra `dev`.
- Recargar `dev` con el seed nuevo: `config/gamification` con los 10 niveles, `repeatCap` y las dos insignias de hito.
- Aprobar el cambio de `progress/{uid}` (`levels`, `repeats`, `level.description`).

**Why:** el código y las pruebas están, pero la celebración solo se vio en capturas (TRAZABILIDAD §8.15). Sin recargar `dev`, el backend sigue con los 6 niveles viejos y sin tope, y la app muestra lo que diga el backend.

**Context:**
- **La celebración no se guarda entre aperturas.** `LevelUpTracker` recuerda el nivel solo mientras la app está abierta. Si se sube de nivel con la app cerrada (por ejemplo, porque la moderación aprobó un reporte), esa subida no se celebra: la próxima apertura toma el nivel nuevo como punto de partida.
- **Guardarlo** en `shared_preferences` por `uid` lo resolvería, si el equipo lo quiere.
- **Quién revisa:** Alberto (D6) y Cody (el exportador).

**Effort:** S
**Priority:** P2
**Depends on:** la revisión de la rama

---

### Topes anti-farming con 14 actividades

**What:** Definir cuántas Gotas XP rinde una zona por día una vez que cada actividad puntúa por separado.

**Why:** Si cada actividad puntúa una vez al día, la Zona Sur rinde 6 eventos diarios y la Norte otros 6. Sin topes, el ranking se vuelve una medida de constancia mecánica.

**Context:** Es la decisión D6 del plan (Sprint 6). El **namespace** de `refId` ya está fijado (ADR-0017).

**Estado (2026-11-20):** ahora urge más. Con ADR-0024 se juegan las 11 actividades de la Zona de juegos, y cada una da 30 Gotas XP provisionales una vez al día: hasta 270 diarias solo con los 9 minijuegos, más las trivias. Un tope por día para `game_completed` en `config/gamification` resolvería lo inmediato.

**Estado (2026-11-25):** con ADR-0028 quedan 9 actividades: 7 juegos con `game_completed` (hasta 210 Gotas XP diarias provisionales) y las 2 trivias. Sigue haciendo falta el tope; D6 ya lo pide (ADR-0027, Alberto).

**Estado (2026-12-05):** ADR-0036 lo propone y está en `main` (#33), en el backend y en el modo local.
- **Lo nuevo suma siempre.**
- **Repetir tiene tope:** repetir preguntas, trivias y retos que ya se hicieron otro día suma hasta 100 Gotas XP por día (`repeatCap` en `config/gamification`).
- **Falta:** aprobar el valor y revisarlo cuando haya datos de uso.

**Effort:** M
**Priority:** P3
**Depends on:** El `refId` a nivel actividad

---

## Documentos de arquitectura

### Cirugía de los documentos de contenido y ADR-0014

**What:** Reescribir la sección de contenido de `DATA_MODEL.md`, corregir `SECURITY.md` y `API_CONTRACTS.md`, y escribir el ADR que registra la decisión.

**Why:** Hoy tres documentos describen tres realidades distintas y ninguna es la que está en Firestore. El choque más duro: `games/{gameId}` documentado con `name`/`type`/`configJson`/`pointsRule`/`published` contra documentos reales con `id`/`zoneId`/`title`/`activities[]`. Y `SECURITY.md:33-34` documenta reglas que **denegarían** las lecturas reales de la app, porque exigen un campo `published` que no existe y anidan `sectors` bajo `rivers`.

**Context:** Es el PR 2 de la revisión, 5 archivos y las tres aprobaciones. Va **después** de que la puerta de CI esté en `main`, para que una discusión sobre el formato de ID de eventos no retenga también el esquema. El ADR es el **0014**, no el 0009: `PLAN_DE_IMPLEMENTACION.md` §3 reserva el 0009 para D1 (contrato de tótems QR) y el 0010 para D3 (consentimiento de menores), que es la razón por la que faltan en `docs/adr/`. `firebase/firestore.rules` **ya es correcto** — el que miente es `SECURITY.md`, y la regla 6 del `CLAUDE.md` dice que manda el archivo.

**Effort:** M
**Priority:** P1
**Depends on:** El esquema ejecutable y la puerta de CI, en `main`

### Que los documentos citen el esquema en vez de repetir la lista de tipos

**What:** `seeds/README.md` y `DATA_MODEL.md` referencian `content-model.schema.json` como lista normativa de los 13 tipos de actividad.

**Why:** Esa lista vive en cuatro lugares sincronizados a mano: la prosa de `firebase/seeds/README.md:47`, la tabla de `DATA_MODEL.md:216`, el `oneOf` del esquema y la clase sellada de Dart. Quien vea una lista edita una lista.

**Context:** La documentación existente queda como la estructura y el esquema como su verificación, no como su competencia. La clase sellada de Dart debería generarse desde el esquema o llevar un test que afirme que sus subtipos coinciden con el enum — así un tipo nuevo es un error de compilación y no una tarjeta en blanco.

**Effort:** S
**Priority:** P2
**Depends on:** El esquema ejecutable

---

## Producto

### Pedir a la UNL acceso a los sensores de HydroMet (D5)

**What:** Enviar a la Universidad Nacional de Loja el pedido de acceso a las lecturas de nivel y de caudal de [HydroMet](https://redhidro.unl.edu.ec/), por una API o un archivo que se actualice solo, y el permiso para mostrarlas con su crédito. El borrador lo tiene Josué (2026-12-12): no está en el repositorio porque lleva los datos de contacto del equipo.

**Why:** Es la única red con sensores en los ríos de Loja que se encontró. RF-05 pide el estado del agua, y hoy Eco-Datos solo tiene el caudal que calcula un modelo (ADR-0039).

**Context:**
- **A quién:** según la página de HydroMet, la red de la cuenca de Loja la administra el WateRS Research Center, que publica ahí su correo. Conviene enviar una copia al [Grupo de Investigación en Hidroinformática](https://unl.edu.ec/investigacion/grupos-investigacion/hidroinformatica).
- **Qué mide:** nivel del agua (m s. n. m.) y caudal (l/s), además de la lluvia y el clima. Falta saber dónde está cada sensor: la prensa local habla de [seis en el Malacatos y el Zamora](https://www.infoloja.ec/2026/06/04/unl-entrega-a-loja-primera-aplicacion-para-monitoreo-del-clima/), y el Municipio, de [varias quebradas](https://www.loja.gob.ec/noticia/2026-06/con-aplicacion-tecnologica-se-monitorea-el-clima).
- **Puede que ya tengan un formato:** en junio de 2026, la UNL y el INAMHI firmaron un [convenio para intercambiar datos](https://www.inamhi.gob.ec/inamhi-y-universidad-nacional-de-loja-fortalecen-la-cooperacion-cientifica-para-la-gestion-hidrometeorologica/).
- **No se toman datos de su página:** no hay permiso, y se rompería con cualquier cambio. No se encontró una API pública.
- **Si dan acceso:** el backend lee y guarda, como con GEOGLOWS, y un DataSource nuevo alimenta la misma pantalla. Como HydroMet mide caudal, también serviría para comprobar el modelo y los umbrales de las alertas.
- Cerrar D5 para los sensores pide un ADR nuevo. La calidad del agua (pH, turbidez) sigue sin fuente.

**Effort:** S
**Priority:** P1
**Depends on:** la respuesta de la UNL

### Quitar "con una persona adulta" de los textos de Cody y de `core/` (E-02)

**What:** Cambiar el aviso de seguridad por "desde un lugar seguro", sin acercarse al agua, en los textos que todavía piden ir con una persona adulta.

**Why:** La enmienda E-02, aceptada por el grupo con ADR-0026, lo quita del §10 porque el público ya no es infantil. Los módulos de Josué se corrigieron en #20, que se integró en la rama de retos después de que esta llegara a `main`; la rama `feature/learning-lecciones-sectores` lo recupera.

**Context:** Quedan:
- `features/rivers/presentation/screens/river_detail_screen.dart` y `sector_detail_screen.dart` ("aléjate y avisa a una persona adulta"), de Cody;
- los `careTip` de `firebase/seeds/app/sector_overlay.json` que la mencionan, de Cody; después, `export_app_content.py`;
- el ejemplo de aviso de `core/widgets/design_system_screen.dart`, compartido.

Cada cambio necesita la revisión de su dueño, y los de contenido, también la revisión docente. La línea F3.4 del plan (jornadas de limpieza) ya pide el aviso nuevo.

**Effort:** S
**Priority:** P2
**Depends on:** nada

### Accesibilidad: dos contrastes bajos y un dato que se lee dos veces

**What:** Corregir tres detalles que ya estaban antes de ADR-0039 y se vieron al revisar Eco-Datos el 2026-12-12.

**Why:** El estándar (§12) pide un contraste de 4.5:1 para el texto, y el lector de pantalla no debería repetir un dato.

**Context:**
- El chip `locked` (`GdrChip`) da 3.8:1: `textMuted` sobre `border`.
- La etiqueta de `GdrMetric` da 4.3:1: `textMuted` sobre `tint`.
- En `_IndexCard` (`eco_data_screen.dart`, de Cody), la barra de progreso se lee con el mismo valor que ya dice el texto ("6 de 6 sectores").

Los dos primeros son de `core/` y sus colores vienen del estándar: cambiarlos pide una enmienda y la aprobación de los tres.

**Effort:** S
**Priority:** P2
**Depends on:** None

### Alinear las pantallas con las capturas aprobadas de Figma

**What:** Revisar con el equipo las diferencias entre la app y las capturas de Figma, y decidir cuáles se llevan a la app.

**Why:** La navegación y el flujo coinciden, pero faltan piezas de Inicio, Zona de juegos, Perfil y Reportes. La lista está en [TRAZABILIDAD](TRAZABILIDAD.md) §8.3.

**Context:** La captura de Zona de juegos usa "pts" y la pestaña Misiones, que contradicen D9 y D2, así que hay que corregirla en Figma. Lo demás depende de D1, D5, D6, la firma de fotos y la moderación.

**Effort:** M
**Priority:** P2
**Depends on:** D1, D5 y D6

### Lugares de interés cerca de los ríos en el mapa

**What:** Mostrar en el mapa parques y otros lugares interesantes cercanos a los ríos, con una ficha breve al tocarlos.

**Why:** El equipo lo pidió para el mapa, pero RF-04 solo incluye el recorrido, los sectores, las capas y la geolocalización. Da más razones para explorar el territorio.

**Context:** No entra en el sprint de estabilización, que no agrega funciones. Los 13 sectores traen 70 `landmarks`, pero son solo nombres sin coordenadas, B1 y B2 no tienen ninguno, y la lista mezcla parques con lugares que no convienen a una app para niños (morgue, cementerio, cantera). Hace falta una lista curada en `firebase/seeds/app/` con nombre, tipo, coordenadas y una frase de nivel 1, revisada por un docente (plan §2.2), más una capa o filtro en el mapa y su panel. No conviene encender los `poi*` del estilo base, que `mapbox_river_map.dart` oculta a propósito: no se controla qué muestran. Nada debe sugerir ir al río solo, de noche o durante una crecida. Al aprobarlo, ampliar RF-04.

**Effort:** M
**Priority:** P2
**Depends on:** Que el equipo elija los lugares y un docente los revise

### Enfoque C: procedencia por párrafo y renderizador golden offline

**What:** Bajar `sourcePage` del sector a cada entrada de `sections[]`, y un renderizador web-only que lea `firebase/seeds/` del disco y pinte los 13 sectores y las 14 actividades sin Firestore ni cuota.

**Why:** Es lo único que esta app tiene y ninguna otra app educativa puede tener: 56 páginas de reportaje urbano local verificado, citable párrafo por párrafo. Convierte la restricción en identidad, y convierte el debate de las lecciones en una función — una lección pasa a ser un recorrido guiado por páginas citadas.

**Context:** Aplazado en la sesión de office hours del 2026-11-17 porque es una decisión de producto y merece su propia sesión, no entrar de pasajero en la estandarización. El costo real es volver a pasar las 56 páginas para asignar la página por sección. El renderizador, en cambio, es barato y paga solo: vuelve testeable offline el contenido, el esquema y los 13 widgets de Josué.

**Effort:** L
**Priority:** P3
**Depends on:** El esquema ejecutable

### Documento índice de sectores, si la lista llega a sentirse lenta

**What:** Un documento con nombre, titular y zona de los 13 sectores, aparte de los documentos completos.

**Why:** Medido: los 13 sectores pesan 121.2 KiB y el mayor 12.3 KB. Si la pantalla de Mapa lista los sectores para mostrar nombre y titular, trae 121 KiB para pintar 13 títulos, porque Firestore cobra bytes leídos y el documento entero viaja.

**Context:** **No hacerlo todavía.** La regla del `CLAUDE.md` sobre abstracciones sin necesidad real aplica, y 121 KiB una vez, con caché después, no es un problema en un Android de gama básica. El número queda escrito para que la decisión sea informada si alguna vez molesta; la salida entonces es este documento índice, no una proyección de campos.

**Effort:** S
**Priority:** P4
**Depends on:** Que exista la pantalla de Mapa (Sprint 4, Cody)

---

## Privacidad y cumplimiento

### Correos de la cuenta en español

**What:** Crear una cuenta con correo y comprobar que llegan los correos de verificación y de restablecimiento. Revisar sus plantillas en español en la consola de `dev` (Authentication → Plantillas) y registrar la SHA-1 de los keystores de debug de Cody y Josué.

**Why:** El recorrido con Google real ya se hizo (#23), pero nadie vio esos correos ni las plantillas. Sin la SHA-1 de cada uno, Google no funciona en sus teléfonos.

**Context:** Viene de "Recorrido de las cuentas en un teléfono con Google" (Completed). Lo puede hacer cualquier integrante. En iOS, `google_sign_in` además necesita el `REVERSED_CLIENT_ID` en `Info.plist`, y no hay Mac para probarlo.

**Effort:** S
**Priority:** P2
**Depends on:** nada

### Pedir el resumen de progreso al vincular un invitado

**What:** Que `POST /progress/refresh` se pida al convertir un invitado en cuenta, sin esperar a volver a entrar.

**Why:** En el recorrido del 2026-11-24 ([TRAZABILIDAD](TRAZABILIDAD.md) §8.8), la cuenta recién vinculada no pidió el resumen: el `uid` no cambia, así que `playerProgressProvider` no vuelve a escuchar, y `ApiProgressEventRepository._open` ya había saltado el resumen por ser invitado. Las misiones del día y de la semana no cambian de vigencia hasta el próximo arranque o la próxima entrada.

**Context:** `core/core_providers.dart` (`playerProgressProvider` escucha solo el `uid`) y `core/data/progress/api_progress_event_repository.dart`. Basta con que el progreso dependa también de `isGuest`.

**Effort:** S
**Priority:** P3
**Depends on:** nada

### Borrar del teléfono lo que deja una cuenta eliminada

**What:** Al eliminar la cuenta, vaciar también su cola de eventos (`EventQueue`) y sus reportes "Por enviar" (`LocalReportRepository`) en el teléfono.

**Why:** `DELETE /me` borra todo en el servidor, pero lo que esperaba conexión queda en `SharedPreferences` con ese `uid`. Nunca se envía (la cuenta ya no existe), aunque sigue ocupando lugar en el teléfono.

**Context:** `DeleteAccountUseCase` (`core/domain/usecases/account_usecases.dart`) hoy borra en el servidor y cierra la sesión. Los eventos son de `core/` (un método nuevo en `ProgressEventRepository`); los reportes, de `features/reports` (Cody), así que hace falta un contrato en `core/` o que la feature escuche la eliminación.

**Effort:** S
**Priority:** P2
**Depends on:** nada

### Invitados anónimos huérfanos en Firebase Auth

**What:** Decidir qué hacer con los usuarios anónimos que quedan en Auth cuando un invitado entra con una cuenta de correo existente, o con una de Google que ya existía.

**Why:** Vincular solo sirve al crear la cuenta; al entrar en una existente, el anónimo queda sin uso. No tiene datos (ADR-0026: un invitado no guarda nada), pero se acumulan.

**Context:** `FirebaseSessionRepository._linkOrSignIn` y `signInWithEmail`. Opciones: borrar el anónimo antes de entrar (si la entrada falla, la persona queda sin sesión) o activar la limpieza automática de usuarios anónimos de Identity Platform, si el plan Spark la permite.

**Effort:** S
**Priority:** P3
**Depends on:** nada

### La transcripción del periódico todavía nombra a una persona menor

**What:** Decidir si se redacta ese nombre en `docs/PERIÓDICO GENERAL TALLER URBANO ARQUITECTÓNICO (2).md`.

**Why:** Los seeds y la app ya no lo traen, pero el repositorio sigue guardándolo en esa transcripción y en el historial de git, que no se reescribe (regla 7).

**Context:** El archivo es la copia fiel del periódico, por eso no se cambió sin decidirlo. Había que resolverlo antes de abrir el repositorio, y ya es público (comprobado el 2026-12-12).

**Effort:** S
**Priority:** P0 (era P1)
**Depends on:** None

---

## Completed

_Al cerrar un ítem, se mueve a esta sección conservando su contenido y agregando la fecha y el commit o PR que lo cerró._

### Validar el `refId` de lecciones y trivias en `POST /events`

**What:** Que el backend compruebe que la lección de `lesson_completed` y `quiz_completed` existe y, cuando las preguntas estén en Firestore, recalcule la trivia.

**Why:** Hoy el backend solo valida el `refId` de `game_completed`. Un cliente alterado puede inventar lecciones y sumar Gotas XP por cada `refId` nuevo (ADR-0022, brecha documentada).

**Context:** API_CONTRACTS §3.4 lo pide. Las reglas actuales dan puntos fijos por tipo, así que el puntaje de la trivia todavía no importa. Desde el 2026-11-20 las lecciones están en `lessons/{id}` y sus preguntas, con `correctIndex`, en `lessons/{id}/questions` (ADR-0019): el backend ya las puede leer.

**Effort:** S
**Priority:** P1
**Depends on:** nada: las lecciones ya están en el seed y en `dev`.
**Cerrado (2026-12-05):** en la rama `feature/gamification-validar-refid-lecciones`, sin integrar. Commits `b4a03d1` y `2b3f2e6`: `POST /events` valida la lección, la pregunta y las respuestas contra `lessons/` (422 `unknown_lesson`, `unknown_question` o `invalid_payload`) y guarda en `progress_events` solo lo validado. Cierra la desviación 29 salvo el puntaje de la trivia, que sigue en "Puntuar la trivia en el servidor".

### Foto en los reportes

**What:** Encender `PHOTO_UPLOADS_ENABLED`, subir la foto desde la app con la firma de `POST /reports/upload-signature` y mandar su `photoUrl` en `POST /reports/new`.

**Why:** RF-07 la pide y DATA_MODEL la exige salvo en `smell`. El backend ya valida la carpeta `reports/{uid}` y la exige cuando está encendida (ADR-0025).

**Context:** ADR-0023: sin invitados y apagado hasta la moderación (D3 ya no aplica, ADR-0026). El tamaño necesita un *upload preset* de Cloudinary. Ojo con el envío sin conexión: la foto se sube antes que el reporte, así que un reporte "Por enviar" tiene que guardar también la foto pendiente.

**Effort:** M
**Priority:** P2
**Depends on:** la moderación
**Cerrado (2026-12-04):** en la rama `feature/mvp-cierre`, sin integrar. Commit `2ef846c`. La app toma o elige la foto y la sube antes del reporte; el backend firma `public_id` y borra las fotos con el reporte y con la cuenta. Falta encenderla en `dev` (ver "Encender la foto de los reportes en `dev`").

### Capa de reportes aprobados y `GET /reports`

**What:** Un listado público de reportes `approved` para la capa del mapa, sin `uid` ni `anonymous`.

**Why:** La regla de `reports` deja leer solo los propios: abrir los aprobados a todos expondría el `uid` (regla 7). El equipo reservó `GET /reports` para este listado.

**Context:** Dos salidas: `GET /reports` en la API con un modelo público (`category`, `sectorId`, `status`, fecha, foto ya moderada), o un documento agregado que regenere el backend al moderar, como el ranking. Decidirlo con la moderación.

**Effort:** M
**Priority:** P2
**Depends on:** Moderación de reportes (ya hecha, ADR-0030)
**Cerrado (2026-12-04):** en la rama `feature/mvp-cierre`, sin integrar. Commit `bfec7f8`, ADR-0035: colección `publicReports` que escribe el backend al moderar, sin `uid` ni foto, y el filtro «Reportes» del mapa.

### Que Retos respete los juegos deshabilitados

**What:** Que la feature `games` no muestre (o muestre como "No disponible") una actividad con `enabled: false`, y que `POST /events` no dé Gotas XP por ella.

**Why:** El admin ya puede deshabilitar un juego desde `/perfil/admin/juegos`, pero hoy no pasa nada: Jugar lo sigue ofreciendo y el backend sigue sumando por él (TRAZABILIDAD, desviación 56).

**Context:** Dueño: Josué. El campo vive en `games/{gameId}.activities[].enabled` y vale `true` si falta (DATA_MODEL). En la app, el mapeo de `FirestoreContentSource` y `GameActivity`; en el backend, `FirestoreProgressStore.activity_exists`, que guarda en caché las actividades por juego (5 min). El contenido empaquetado no trae el campo, así que en el modo local todo sigue habilitado.

**Effort:** S
**Priority:** P1
**Depends on:** None
**Cerrado (2026-12-04):** en la rama `feature/mvp-cierre`, sin integrar. Commit `b615f45`: la app oculta las actividades con `enabled: false` y `POST /events` responde 422 `activity_disabled`. Cierra la desviación 56.

### Lecciones de los sectores que no tienen una

**What:** Escribir una lección para A1, A4, B1, C2, C3, C4 y C5, cada una con su trivia y su misión, y después las tres dificultades por sector que pide el Sprint 8.

**Why:** Explora tiene 7 lecciones: 6 de sectores (A2, A3, B2, B3, C1 y C6) y la de inundaciones, de toda la ciudad. El periódico documenta 13 sectores.

**Context:**
- **Cómo:** una lección es un archivo en `firebase/seeds/lessons/` y su misión, una entrada en `firebase/seeds/app/gamification.json`.
- **Validación:** `export_app_content.py` valida el nivel 1 (2 a 4 frases de hasta 16 palabras), las fuentes y que los IDs de pregunta no se repitan entre lecciones, porque son el `refId` de `question_answered`. También valida que cada misión pida una lección que existe.
- **Cuidado al escribir:**
  - Citar solo párrafos del periódico, no infografías.
  - Evitar abreviaturas con punto ("Av."), que el validador cuenta como fin de frase.
  - Dar el aviso de seguridad "desde un lugar seguro" (E-02).
- **Revisiones pendientes:**
  - Las 4 lecciones del 2026-12-03 esperan la revisión docente.
  - La recompensa de sus misiones (100 Gotas XP, como la del Malacatos) es un valor provisional de D6, de Alberto.
- **Después:** recargar `dev`.

**Effort:** M
**Priority:** P2
**Depends on:** la revisión docente de las 4 lecciones nuevas, para escribir las siguientes con lo que corrija
**Cerrado (2026-12-04):** en la rama `feature/mvp-cierre`, sin integrar. Commit `9eb9fee`: 14 lecciones y 42 preguntas. Sigue en "Las tres dificultades por sector (Sprint 8)".

### El entity `Game` no puede representar los juegos reales del periódico

**What:** Rediseñar `Game` para que un documento `games/{A5|B4|C7}` con varias actividades quepa en el modelo, o partirlo en `Game` (página de zona) + `Activity` (cada reto).

**Why:** Hoy un `Game` tiene exactamente un `GameConfig`, pero `games/A5` es **un** documento con **6** actividades (`joke`, `word_search`, `open_questions`, `maze`, `spot_the_errors`, `quiz`), `B4` tiene 2 y `C7` tiene 6. El modelo actual no puede cargar el contenido que ya está en Firestore.

**Context:** `guardianes_del_rio/lib/features/games/domain/entities/game.dart` modela `Game{id, title, description, config, zone}` con `config` como clase sellada (`TriviaConfig`, `WordSearchConfig`, `CrosswordConfig`). `FakeGameRepository` resuelve el desajuste inventando un `Game` por actividad, con ids que **no existen en el seed** (`sopa-letras-sur`, `trivia-malacatos`) en lugar de `A5` más el `id` de la actividad. Cuando el repositorio real reemplace al fake, esos ids cambian — y con ellos el `refId` de `game_completed`, que es contrato de los tres. Las actividades del seed **ya traen `id`**, así que el arreglo es de forma, no de datos. Empezar por `firebase/seeds/games.json` y contar: 3 documentos, 14 actividades, 13 tipos.

**Estado (2026-11-18):** implementado en [ADR-0018](adr/0018-juegos-como-paginas-con-actividades.md). Falta la aprobación de los tres.

**Effort:** M
**Priority:** P0
**Depends on:** None (pero fijar esto antes de escribir el repositorio real de Firestore)

**Cerrado:** 2026-11-18, [ADR-0018](adr/0018-juegos-como-paginas-con-actividades.md); en `main` desde #14. Falta la aprobación de los tres (sección "Los tres").

### `refId` a nivel actividad en el esquema de eventos

**What:** Cambiar el ID determinista de `game_completed` para que distinga actividades dentro de una misma página de zona.

**Why:** `API_CONTRACTS.md:118` define `{uid}_{gameId}_game_completed_{yyyymmdd}`. Con tres documentos de juego y 14 actividades, un niño que termina la sopa de letras de A5 y después el laberinto de A5 genera **el mismo ID**: el segundo se descarta por idempotencia y no puntúa. La unidad real de juego es la actividad, no la página.

**Why ahora:** El cliente ya tiene entities de juegos y un repositorio fake con ids inventados. Cada día que pasa, más código asume la granularidad equivocada.

**Context:** Dueño del esquema de eventos: Alberto; los emisores viven en el módulo de Josué, así que la regla 5 del `CLAUDE.md` exige PR aprobado por los tres. Las actividades del seed ya traen `id`, así que no hay que inventar nada: alcanza con `{uid}_{gameId}-{activityId}_..._{yyyymmdd}`. Pendiente dentro de esto: decidir si es un tipo nuevo (`activity_completed`) o `game_completed` cambia de granularidad. Inclinación registrada: cambiar la granularidad y documentarlo, para no multiplicar tipos de evento antes de tener uno funcionando.

**Estado (2026-11-18):** implementado así en [ADR-0017](adr/0017-refid-por-actividad-en-game-completed.md). Los `id` de actividad del seed ya traen el prefijo del juego (`A5-wordsearch`), de modo que ese `id` es el `refId`. Falta la aprobación de los tres.

**Effort:** S (el cambio) / M (ponerse de acuerdo)
**Priority:** P0
**Depends on:** None

**Cerrado:** 2026-11-18, [ADR-0017](adr/0017-refid-por-actividad-en-game-completed.md); en `main` desde #14. Falta la aprobación de los tres.

### Moderación de reportes

**What:** `PATCH /admin/reports/{id}` para que un admin cambie el estado (`in_review`, `approved`, `resolved`, `rejected`), con `moderatedBy` y `moderatedAt`, y emitir `report_approved` al aprobar.

**Why:** Desde ADR-0025 los reportes llegan al backend, pero nadie los revisa: todos se quedan en "Recibido". La app ya escucha el estado en Firestore, así que el cambio se verá solo en "Mis reportes".

**Context:** Dueño: Alberto (plan, Sprint 6). API_CONTRACTS §4, SECURITY §9 (nada público sin moderación). El rol sale del custom claim (`CurrentUser.role`); desde ADR-0029 solo existe `admin`, y el guardián `admin_user` de `routers/admin.py` ya sirve. El panel de reportes (`/perfil/admin/reportes`) es donde iría el cambio de estado. El evento `report_approved` usa el ID determinista de §3.2 con el `refId` del reporte. Avisar del cambio por FCM es del Sprint 7.

**Estado (2026-12-03):** hecho en la rama `feature/admin-moderacion-reportes` ([ADR-0030](adr/0030-moderacion-de-reportes-y-retiro-de-reports-all.md)): `PATCH /admin/reports/{id}`, `report_approved` por la vía de servidor (idempotente, sin evento para invitados y sin avanzar la racha) y "Cambiar estado" en el panel. Falta la aprobación de los tres, el valor en Gotas XP (D6) y probarlo en un teléfono.

**Effort:** M
**Priority:** P1
**Depends on:** roles por custom claims en `dev`

**Cerrado:** 2026-12-03, #24. Falta la aprobación de los tres y el valor de `report_approved` en Gotas XP (D6); el recorrido en un teléfono quedó en "Recorrido del panel de administración en un teléfono".

### Cerrar o retirar `GET /reports/all`

**What:** Dejar `GET /reports/all` solo para el rol `admin`, o quitarla ahora que existe `GET /admin/reports`.

**Why:** Hoy cualquier sesión, también un invitado, lee todos los reportes, incluidos los sin moderar con su descripción en texto libre. Choca con "nada público sin moderación" (regla 7; TRAZABILIDAD, desviación 49). No expone el `uid`.

**Context:** La pidió el equipo antes del panel. Si la capa del mapa la necesita, que liste solo `approved` y `resolved` (lo que hacía su primera versión) en vez de abrir todo.

**Estado (2026-12-03):** retirada en la rama `feature/admin-moderacion-reportes` ([ADR-0030](adr/0030-moderacion-de-reportes-y-retiro-de-reports-all.md)): ninguna pantalla la usaba y `GET /admin/reports` cubre al admin. Pendiente de la aprobación del equipo.

**Effort:** S
**Priority:** P1
**Depends on:** decisión del equipo

**Cerrado:** 2026-12-03, #24: retirada. Falta la aprobación de los tres (ADR-0030).

### Desplegar la regla de `reports` en `dev`

**What:** `firebase deploy --only firestore:rules` desde `main`, una vez aprobada la rama `feature/reports`.

**Why:** Sin la regla, la consulta de "Mis reportes" falla por permisos. La app lo aguanta (muestra lo del teléfono y lo registra en la consola), pero un reporte ya enviado no aparece en el seguimiento.

**Context:** CLAUDE.md, comandos de Firebase. Conviene hacerlo junto con la recarga de `dev`.

**Estado (2026-12-03):** desplegada desde `main` por Alberto, junto con la recarga de `dev` (34 tests de reglas en verde antes del deploy). Falta el recorrido de reportes en un teléfono físico (Cody).

**Effort:** S
**Priority:** P1
**Depends on:** aprobar `feature/reports`

**Cerrado:** 2026-12-03, desplegada desde `main` por Alberto. El recorrido de reportes en un teléfono quedó en "Recorrido del panel de administración en un teléfono".

### Las claves de Firebase `dev` siguen en el historial de git

**What:** Rotar las claves, restringir las nuevas y eliminar las viejas. No se hará otra reescritura del historial.

**Why:** El force push del 2026-11-18 buscaba borrarlas, pero siguen en `firebase_options_dev.dart` y `google-services.json` del commit `a11550e`, presente en `main` y en las ramas de trabajo. Son las mismas que usa hoy el `.env`, y los commits anteriores también siguen accesibles por SHA.

**Context:** Rotarlas deja sin valor lo que quedó en el historial. Después, cada integrante actualiza `.env` y `google-services.json` y vuelve a correr `build_runner` (ADR-0013). La nota de seguridad va en `SECURITY.md`.

**Effort:** S
**Priority:** P0
**Depends on:** None

**Cerrado:** 2026-11-23: Alberto rotó las claves, restringió las nuevas y eliminó las viejas (ADR-0013). Las viejas siguen en el historial, pero ya no sirven.

### Recorrido de las cuentas en un teléfono con Google

**What:** Con la SHA-1 registrada, hacer el recorrido del plan de ADR-0026 en un teléfono físico contra `dev`, con una cuenta de Google real. El del AVD contra el Emulator Suite ya se hizo el 2026-11-24 ([TRAZABILIDAD](TRAZABILIDAD.md) §8.8), salvo Google.

**Why:** El AVD no tiene una cuenta de Google y el emulador de Auth no prueba el Google real: "Continuar con Google" solo se probó con dobles y cancelando la ventana. Tampoco se vio el correo real de verificación ni el de restablecimiento.

**Context:** Rama `feature/auth-cuentas`. Antes, en la consola de `dev`: revisar en español las plantillas de verificación y de restablecimiento (Authentication → Plantillas), confirmar el proveedor Google y la SHA-1 de cada keystore de debug, y poner `GOOGLE_SERVER_CLIENT_ID` en `.env` (después, `build_runner`). En iOS, `google_sign_in` además necesita el `REVERSED_CLIENT_ID` como esquema de URL en `Info.plist` (y `GoogleService-Info.plist`); sin eso, "Continuar con Google" falla, y no hay Mac para probarlo. Anotar el resultado en [TRAZABILIDAD](TRAZABILIDAD.md) §8, como en §8.7.

**Estado (2026-12-03):** Google real hecho en un Pixel 8 contra `dev`, con la API local por `adb reverse`: cuenta, `users/{uid}` sin correo, alias, Gotas XP del backend y reporte ([TRAZABILIDAD](TRAZABILIDAD.md) §8.11). **Falta:** crear una cuenta con correo y ver que llegan los correos de verificación y de restablecimiento, revisar las plantillas en español y registrar la SHA-1 de Cody y Josué. Puede hacerlo otro integrante.

**Effort:** S (lo que falta)
**Priority:** P1
**Depends on:** nada

**Cerrado:** 2026-12-03, #23 ([TRAZABILIDAD](TRAZABILIDAD.md) §8.11). Lo que faltaba pasó a "Correos de la cuenta en español".

### Gotas XP por actividad informativa (ADR-0027)

**What:** Eventos `daily_login` (racha) y `content_viewed` (primera consulta de contenido marcado con `priority: high`: historias de ríos, informes ambientales, lecturas de sensores), en los dos motores y en `progress_cases.json`, con su test de idempotencia.

**Why:** D6 decidida por el grupo: con la app centrada en lo informativo, leer tiene que dar Gotas XP.

**Context:** El motor ya lleva la racha (`streak` en `backend/app/services/points_engine.py`). Cambia el esquema de eventos: PR de los tres. Cody marca el contenido de alta prioridad en los seeds.

**Estado (2026-12-03, rama `feature/gamification-gotas-informativas`):** hecho en los dos motores, con 5 y 10 Gotas XP provisionales. Están marcados los 3 ríos, los 13 sectores y el Eco-Datos de los 3 ríos (19 contenidos en `contentRewards`). Falta lo siguiente:
- que Cody revise las marcas y la emisión en `rivers` y `water_quality`, que son módulos suyos;
- `sensor_reading`, que espera a D5;
- recargar `dev` con el seed nuevo (`config/gamification` con `contentRewards`). Mientras no se recargue, la API responde 422 `unknown_content` y la app descarta el evento;
- el tope diario de D6.

**Effort:** M
**Priority:** P1
**Depends on:** las cuentas (un invitado no emite eventos)

**Cerrado:** 2026-12-03, #25; `dev` recargado con `contentRewards` el mismo día. Lo que faltaba pasó a "Revisar las Gotas XP informativas en `rivers` y `water_quality`" y a "Topes anti-farming"; `sensor_reading` espera a D5.

### Alinear el público objetivo en la documentación

**Cerrado:** 2026-11-23, rama `docs/giro-publico-y-cuentas` ([ADR-0026](adr/0026-plataforma-de-reportes-para-jovenes-con-cuentas-propias-y-google.md), D14). El grupo decidió jóvenes y público general, sin enfoque infantil: se reescribieron la línea "Público" y la regla 7 de CLAUDE.md, el §2 del plan (checklist de accesibilidad), SECURITY, RF-01 y la enmienda E-02 del estándar.

### Perfil de administración

**What:** Que un admin pueda, desde la app: ver y eliminar reportes; ver y eliminar cuentas; ver las preguntas de los quizzes, editarlas y habilitar o deshabilitar juegos. Con solo dos roles.

**Why:** Hacía falta revisar y limpiar lo que entra y ajustar los juegos sin tocar Firestore a mano.

**Effort:** L
**Priority:** P1
**Depends on:** None

**Cerrado:** 2026-11-28, rama `features/soycody/superusuario` ([ADR-0029](adr/0029-perfil-de-administracion-y-dos-roles.md)); en `main` desde #21.
- **Roles:** `user` y `admin`; se quitó `moderator`.
- **Backend:** 8 rutas bajo `/admin` (reportes, cuentas, quizzes y juegos), todas con 403 `forbidden` sin el claim `admin`. También `GET /reports/all` y el 503 `auth_not_configured` cuando uvicorn arranca sin credenciales.
- **App:** feature `admin` con el panel en `/perfil/admin`, `AdminGate` y el acceso en Perfil solo para un admin. `ApiClient` suma `get`.
- **Pruebas:** 395 de Flutter y 344 del backend, más 14 contra los emuladores (transacciones, borrado y un token real de admin).
- **Falta:** lo de la sección "Administración". *(2026-12-03: `GET /reports/all` se retiró con #24.)*

### D11: rediseño de los minijuegos (Josué)

**What:** Propuesta y ADR para reorientar los minijuegos a la concientización ambiental de jóvenes y adultos: qué actividades quedan, cuáles se rehacen o salen, una o dos mecánicas nuevas y si la pestaña Jugar sigue en la barra.

**Why:** Dirección del grupo del 2026-11-23 (ADR-0026). Las 11 actividades actuales se escribieron para niños.

**Context:** Las mecánicas viven en `features/games/domain/entities/*_play.dart`; las adaptaciones, en `firebase/seeds/app/game_overlay.json` y `app_games.json`. Hasta el ADR, los juegos quedan como están, detrás de la cuenta.

**Effort:** M
**Priority:** P1
**Depends on:** acuerdo del grupo

**Cerrado:** 2026-11-25, rama `feature/games-retos-concientizacion` ([ADR-0028](adr/0028-retos-de-concientizacion-para-jovenes-y-adultos.md), propuesta). Josué decidió con la dirección del grupo:
- **Pestaña:** Jugar pasa a llamarse Retos (enmienda E-03).
- **Quedan 6:** el crucigrama, las dos sopas de letras, las dos trivias con preguntas reescritas y el Limpiador, ahora con contrarreloj, récord en el teléfono y un modo sin tiempo.
- **Salen 5:** el laberinto, une con líneas, el reto visual, el detective y encuentra los errores, marcados con `retired` en el overlay. Se borró su código.
- **Nuevos:** "¿Esto se reporta?" (lleva a hacer un reporte), "Mitos y datos" y "¿Cuánto crees?". Cada tarjeta y pregunta cita su fuente en el periódico, y el exportador lo valida.
- **Falta:** la aprobación del grupo en el PR, la revisión docente de los textos y recargar `dev` (`SCHEMA_VERSION` 3).

### Cuentas: registro con correo y Google, CRUD y acceso con cuenta (ADR-0026)

**What:** Registro con correo y contraseña (verificación y "Olvidé mi contraseña") y con Google; `POST/PATCH/DELETE /me` con alias regulado; "Eliminar mi cuenta" que borra todo; roles `user`/`moderator`/`admin` con `POST /admin/users/{uid}/role`; invitado solo para lo informativo (403 `account_required` en `POST /events` y `POST /reports/new`), y reportar con el correo verificado. Ocultar el ranking de muestra (D12).

**Why:** Reemplaza a D3, descartada. Sin esto nadie puede crear su cuenta: hoy solo existen las creadas a mano en la consola.

**Context:** Plan aprobado el 2026-11-23 (PR 2, rama `feature/auth-cuentas`). `SessionRepository` ya tiene `signInAsGuest`, `signInWithEmail` y `signOut`. Google ya está activo en `dev` con la SHA-1 de Alberto, y `GOOGLE_SERVER_CLIENT_ID` va en `.env` (`client_type: 3` de `google-services.json`). Registrarse desde un invitado vincula la credencial (`linkWithCredential`).

**Effort:** L
**Priority:** P0
**Depends on:** este PR de documentos

**Cerrado:** 2026-11-24, rama `feature/auth-cuentas`, sin integrar.
- **App:** `SessionRepository` con `registerWithEmail`, `signInWithGoogle` (`GoogleSignInSource` con `google_sign_in` 7.2), `sendPasswordReset`, `sendEmailVerification`, `refreshUser` y `watchUser`; desde un invitado se vincula. `AccountRepository` en `core/` (`users/{uid}` y `/me`). Bienvenida con cuatro caminos, "Entrar / Crear cuenta" en `/bienvenida/cuenta`, Perfil con alias, verificación, contraseña y "Eliminar mi cuenta" con dos confirmaciones, `AccountGate` en reportes (con el correo verificado), Jugar, Misiones e Insignias. Un invitado no envía eventos (`EventStatus.notCounted`). El ranking sale de Perfil.
- **Backend:** `POST/PATCH/DELETE /me`, `POST /admin/users/{uid}/role`, alias regulado (`services/alias.py` y `app/data/blocked_words.txt`), rol por defecto `user`, y 403 `account_required` y `email_not_verified` donde corresponde.
- **Reglas:** `users/{uid}`: solo su dueño lo lee y nadie lo escribe (5 pruebas).
- **Pruebas:** 366 de Flutter, 286 del backend más 7 contra los emuladores y 34 de reglas.
- **Desviaciones:** TRAZABILIDAD §7, filas 41 a 47.
- **Recorrido en el AVD (2026-11-24):** TRAZABILIDAD §8.8; encontró que eliminar la cuenta volvía a crear el perfil, ya corregido.
- **Falta:** Google real en un teléfono (ítem "Recorrido de las cuentas en un teléfono con Google").

### Textos de reportes que no distinguen el modo servidor

**What:** En el modo servidor, la tarjeta "Versión de prueba" de la confirmación ("Por ahora tus reportes se guardan solo en tu teléfono") y el aviso de privacidad del formulario ("En esta versión de prueba el reporte se guarda en tu teléfono") son falsos: el reporte va a `POST /reports/new`. Mostrar esos textos solo en el modo local, o cambiarlos.

**Why:** Quien reporta lee que su reporte no salió del teléfono cuando sí llegó al servidor. Con ADR-0026 también cambia "Estoy en un lugar seguro y con una persona adulta" por "Estoy en un lugar seguro"; las dos cosas entran en el PR de cuentas. Visto en el emulador el 2026-11-23 ([TRAZABILIDAD](TRAZABILIDAD.md) §8.7).

**Context:** `features/reports/presentation/` (Cody; los reportes son de Alberto según API_CONTRACTS §7). El ViewModel necesita saber el modo sin importar Firebase (regla 1): por ejemplo, un flag del repositorio de reportes.

**Priority:** P2
**Depends on:** nada

**Cerrado:** 2026-11-24, rama `feature/auth-cuentas`. La confirmación y el detalle muestran "Qué pasa con tu reporte" en el modo servidor y "Versión sin servidor" en el local, y el aviso de privacidad del formulario también cambia según el modo (`serverProgressProvider`, de `core/`). La casilla dice "Estoy en un lugar seguro" y donde decía "un docente" ahora dice "la moderación".

### `POST /reports`: enviar los reportes al backend

**What:** Crear un reporte en estado `received` en el backend y que la app lo envíe y lo siga.

**Why:** Hasta ahora los reportes se guardaban solo en el teléfono y nunca llegaban a nadie.

**Context:** API_CONTRACTS §4 y RF-07. La moderación, la foto y la capa del mapa quedan como ítems propios en "Backend y CI".

**Effort:** L
**Priority:** P2
**Depends on:** None

**Cerrado:** 2026-11-22, rama `feature/reports` ([ADR-0025](adr/0025-reportes-en-el-servidor-con-envio-sin-conexion.md)), sin integrar.
- **Backend:** `POST /reports/new` (la ruta `GET /reports` queda para el listado). Valida con `ReportIn` (un `uid` o `status` del cliente es un 422), comprueba el sector en `sectors/` y la foto, y crea `reports/{uid}_{id}` una sola vez: un reenvío recibe 200 con el mismo reporte. `ReportStatus` incluye `rejected`.
- **App:** `ApiReportRepository` guarda el reporte como "Por enviar" antes de enviarlo y lo reintenta con espera creciente y al abrir "Mis reportes". "Mis reportes" escucha `reports where uid == yo` en Firestore y suma los pendientes.
- **Reglas:** cada usuario lee solo sus reportes; nadie escribe desde la app (6 pruebas nuevas).
- **Pruebas:** `test_create_report_api.py`, `test_report_schemas.py`, `test_emulator_reports.py` (contra el emulador) y `api_report_repository_test.dart`.
- **Falta:** el recorrido en un teléfono (ver "Recorrido del panel de administración en un teléfono"). *(La regla se desplegó en `dev` el 2026-12-03.)*

### Falta `bun`: seis ayudantes de gstack no corren en esta máquina

**What:** Instalar `bun` en el entorno de desarrollo de Windows.

**Why:** Sin él fallan `gstack-review-log`, `gstack-tasks`, `gstack-plan-reality`, `gstack-redact`, `gstack-office-hours-review` y `gstack-learnings-log`. Consecuencia concreta: las revisiones de plan se completan pero **no se pueden publicar como revisiones guardadas**, así que el tablero de `/ship` nunca las reconoce y el aprendizaje entre sesiones no se acumula.

**Context:** Sí funcionan `gstack-skill-start`, `gstack-skill-end`, `gstack-config`, `gstack-slug`, `gstack-paths` y `gstack-review-read`. La revisión de ingeniería del 2026-11-17 quedó completa en su archivo pero sin registro; su comando de persistencia está al final de ese documento para correrlo cuando `bun` esté disponible.

**Effort:** S
**Priority:** P3
**Depends on:** None

**Cerrado:** 2026-11-19. `bun` 1.4.5 quedó instalado y `gstack-redact`, que lo necesita, corre en esta máquina.

### Traducir los textos del sistema para el lector de pantalla

**What:** Cargar las traducciones de Material en español (`flutter_localizations`).

**Why:** En el Pixel 8 el lector de accesibilidad recibe textos en inglés, como "500 characters remaining" en el contador del reporte y "Dismiss" en las hojas inferiores (RNF-05 y RNF-06).

**Context:** Lo descubrió el recorrido en el teléfono. Conviene probarlo junto con TalkBack, que sigue pendiente.

**Effort:** S
**Priority:** P1
**Depends on:** None

**Cerrado:** 2026-11-19, rama `feature/sprint-estabilizacion-cimientos`. `GuardianesApp` carga `GlobalMaterialLocalizations.delegates` con el locale `es_EC`, que en Flutter usa los textos del español de Latinoamérica: el contador se anuncia "Quedan 500 caracteres" y el cierre de las hojas, "Descartar". `test/app_test.dart` lo comprueba a 360 de ancho y con el texto al 130 %. En iOS se declaró `es` en `CFBundleLocalizations`, sin probar (no hay Mac). Falta oírlo con TalkBack en un teléfono.

### Las reglas de Firestore solo tienen tests para `sectors`

**What:** Extender `firebase/tests/firestore.rules.test.mjs` a `zones`, `games` y `content`.

**Why:** La app lee cuatro colecciones y solo una tiene verificación de reglas. Una regla futura que abra escritura o cierre lectura en las otras tres pasaría sin que nada falle, y el síntoma sería una pantalla vacía.

**Context:** El runner ya existe y no consume cuota (`firebase/package.json` → `npm test`, con emulador y `@firebase/rules-unit-testing`). Son las mismas tres aserciones que ya tiene `sectors`: lectura autenticada sí, lectura anónima no, escritura de nadie — ni con `role: admin`.

**Effort:** S
**Priority:** P2
**Depends on:** None

**Cerrado:** 2026-11-19, rama `feature/sprint-estabilizacion-cimientos`. `firebase/tests/firestore.rules.test.mjs` recorre una tabla con `zones`, `sectors`, `games` y `content` y aplica a cada una las tres aserciones de `sectors` (12 pruebas). Una mutación que deja escribir `games` hace fallar solo su prueba. De paso se corrigió `npm test`: `node --test tests/` falla en Node 22, que trata la carpeta como un archivo; ahora nombra el archivo de pruebas. `firestore.rules` no cambió.

### El validador del seed no tiene ni un test

**What:** `pytest` en `backend/requirements.txt` y `backend/tests/test_seed_validation.py`.

**Why:** `validate()` ya detecta seis clases de error (IDs duplicados, IDs inválidos, documento > 1 MiB, array dentro de array, `zoneId` inexistente, `sectorId` inexistente) y ninguna tiene cobertura. Si un refactor pierde la llamada al esquema, el build sigue verde y la puerta deja de existir sin que nadie se entere.

**Context:** `backend/requirements.txt` solo trae `firebase-admin>=6.5`; no hay pytest ni carpeta de tests, aunque el `CLAUDE.md` lo exige para backend. Cubrir: las tres formas de romper el esquema, las seis clases existentes, y que `--dry-run` sale con código 0 sin credenciales. El plan de pruebas detallado está en el artefacto de la revisión de ingeniería.

**Effort:** M
**Priority:** P1
**Depends on:** El esquema ejecutable

**Cerrado:** 2026-11-19, rama `feature/sprint-estabilizacion-cimientos`. `backend/tests/test_seed_validation.py` cubre las siete clases de error de `validate()` (incluida la edad exacta de un menor, con 18 como límite), los chequeos de juegos y de menores de `export_app_content.py` y que `--dry-run` sale con código 0 sin credenciales. Las tres pruebas que rompen el esquema quedan para cuando exista (ítem "Esquema ejecutable del contenido y primera puerta de CI").

### Errores del seed que salen como excepción en vez de mensaje

**What:** Capturar `JSONDecodeError` en `load_json` y la falta de `id` en `build_documents`.

**Why:** Una coma de más en un sector levanta un traceback de Python; un archivo sin `id` levanta `KeyError`. Las dos cosas pasan **antes** de la ruta de errores, así que el script nunca llega a imprimir su "❌ El seed tiene errores, no se subió nada". En CI eso es un stack trace en vez de una línea que dice qué archivo arreglar.

**Context:** `backend/scripts/seed_firestore.py:36-38` (`load_json`), `:44` y `:50` (indexado de `["id"]`). Todo error de forma del seed debería salir por la lista que devuelve `validate()`.

**Effort:** S
**Priority:** P2
**Depends on:** None

**Cerrado:** 2026-11-19, rama `feature/sprint-estabilizacion-cimientos`. `build_documents()` junta los errores de forma (archivo ausente, no UTF-8, JSON mal formado con línea y columna, lista u objeto esperado, falta de `id`) y el script los muestra en su lista con el archivo, sin traceback. También se corrigió que, con la salida redirigida en Windows (cp1252), el propio "❌" tiraba el script. `export_app_content.py` nombra el archivo cuando un JSON está mal formado. Además, los dos validadores rechazan una edad que no sea un número entero (`"12"` o `12.0` se saltaban la regla de menores).

### Las carpetas de escritorio siguen en el repo

**What:** Quitar `windows/`, `linux/` y `macos/` del proyecto Flutter.

**Why:** El producto es solo móvil, generaban ruido en `git status` y en Windows obligaban a activar el modo desarrollador para compilar con plugins.

**Cerrado:** 2026-11-17, rama `feature/mvp-ui`.

### El "Estado actual" del CLAUDE.md no coincide con el repo

**What:** Reescribir esa sección y dejarla al día.

**Why:** Afirma que `core/` tiene `Failure`, `AppConfig`, `AppUser` y `ProgressEvent` con test, y que las features son "11 carpetas solo con README". En `main` ya hay navegación completa, cuatro widgets compartidos, `retry_policy`, y tres features (games, learning, missions) con domain, data y presentation. Es el primer archivo que lee cualquier agente y cualquier dev nuevo.

**Context:** También quedó desactualizado el apartado de Mapbox: el ADR-0013 movió la configuración del cliente a `.env`, así que `--dart-define=MAPBOX_TOKEN` ya no es la forma. Verificar contra `guardianes_del_rio/lib/core/config/env.dart` y `.env.example`.

**Effort:** S
**Priority:** P2
**Depends on:** None

**Cerrado:** 2026-11-18, rama `feature/mvp-cierre`.

### El contenido del periódico está duplicado dentro del código Dart

**What:** Sacar el contenido literal de `FakeGameRepository` y dejar que los fakes lean del seed o de un fixture generado desde él.

**Why:** `fake_game_repository.dart` copia las 12 palabras y las 13 filas completas de la grilla de la sopa de letras desde `firebase/seeds/games.json`. Es una tercera copia de la misma verdad, además del seed y de Firestore. Si la grilla se corrige en el periódico, la copia en Dart no se entera y nadie lo nota.

**Context:** El fake está bien como andamiaje y lo dice en su propio comentario ("datos simulados"), pero es exactamente el patrón de divergencia que el trabajo de estandarización vino a cerrar. Opción más barata: un fixture JSON en `test/` o `assets/` generado desde `firebase/seeds/` y leído por el fake, de modo que exista un solo origen. Ver el ADR-0014 cuando se escriba.

**Effort:** S
**Priority:** P0
**Depends on:** El rediseño de `Game` de arriba

**Cerrado:** 2026-11-18, rama `feature/games-modelo-actividades`: `FakeGameRepository` salió de `lib/` y los juegos se leen de `assets/content/games.json`.

### Nombres de menores en los sectores B2 y C3

**What:** Seudonimizar a las dos personas menores de edad citadas en los testimonios antes de cualquier carga a producción.

**Why:** La regla 7 del `CLAUDE.md` y la LOPDP de Ecuador exigen minimización de datos de menores, y nada público sin moderación.

**Context:** De las dos salidas posibles (consentimiento firmado o alias con rango de edad) se eligió el alias: no necesita trámite y conserva el testimonio.

**Cerrado:** 2026-11-18, rama `feature/content-seudonimizar-menores`. Los seeds traen `author` como alias y `ageRange`, y los validadores rechazan una edad exacta menor de 18. `dev` se recargó con los seudónimos el 2026-12-03.

### Un 422 de `POST /events` invita a reintentar en la lección y la trivia

**What:** Que la lección y la trivia no digan "Inténtalo otra vez en un momento" cuando `POST /events` rechaza el evento con un 422 (`ValidationFailure`).

**Why:** `LessonViewModel.complete()` y `TriviaViewModel.finish()` devuelven `false` ante cualquier `Failure`, y `lesson_screen.dart` y `trivia_screen.dart` muestran ese mensaje: la lección no se completa y la trivia no llega a su resultado. Pero reintentar vuelve a dar 422, porque el evento es el mismo. Desde la validación de lecciones pasa, por ejemplo, con una lección que el backend no conoce (ver "Desplegar la API en Render").

**Context:** Dueño: Josué (`learning`). `ApiProgressEventRepository` ya separa los casos: lo temporal queda pendiente, y un 403 o un 422 se descartan de la cola y se lanzan como `Failure`. La pantalla tiene que distinguir un `ValidationFailure` de un error que sí vale la pena reintentar.

**Effort:** S
**Priority:** P2
**Depends on:** None
**Cerrado (2026-12-09):** en `main` con #38. Ante un `ValidationFailure`, la lección (`LessonSave.rejected`), la trivia (`QuizSubmissionStatus.rejected`) y los retos (`GameOutcome.rejected`) terminan sin Gotas XP, explican que no se pudo registrar y no ofrecen reintentar. De paso, la lección dice que sus Gotas XP llegan con el internet cuando quedó pendiente, y que sin cuenta no suman, en vez de "Ya habías terminado esta lección". Pruebas en `lesson_flow_test.dart`, `trivia_flow_test.dart`, `game_play_flow_test.dart` y `game_activity_viewmodel_test.dart`.

### Un alias propuesto puede caer en una palabra bloqueada

**What:** Que `test_a_proposed_alias_always_passes` (`backend/tests/test_alias.py`) no falle nunca: `alias.propose()` no debería poder armar un alias que `alias.validate()` rechace.

**Why:** El 2026-12-04 falló una vez en `verify.mjs --scope=all`, con `InvalidAlias: Ese alias no está permitido`, en una rama que no toca el backend. Después pasó 5 de 5 veces corriéndolo solo. Si pasa en la app, el alias que propone el servidor no se puede guardar.

**Context:** La prueba pide 200 alias al azar. Por el traceback, lo más probable es que alguna combinación de las palabras de `propose()` forme por dentro una palabra bloqueada de 5 letras o más, porque `validate()` busca esas palabras también dentro del texto unido. No se reprodujo con una semilla fija. La solución puede ser que `propose()` valide lo que arma y reintente, o que las listas de palabras de `propose()` se prueben contra la lista de bloqueadas.

**Effort:** S
**Priority:** P2
**Depends on:** None
**Cerrado (2026-12-09):** en `main` con #38. Con los números leídos como letras, 10 de las 126.000 combinaciones forman una palabra bloqueada (por ejemplo, `Pava de Monte 7450`). `propose()` ahora valida lo que arma y sortea otra vez, hasta 20 veces. `test_propose_draws_again_when_the_number_forms_a_blocked_word` fija el sorteo y fallaba antes del cambio. Revisa Alberto.
