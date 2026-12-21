# DATA_MODEL.md — Modelo de datos

> Entregable 4. Entidades de dominio, relaciones y persistencia en Firestore.
> Convención: las **entidades de dominio** (Dart, `domain/entities/`) son clases inmutables sin nada de Firebase; los **modelos de persistencia** (DTOs, `data/models/`) saben serializarse de/hacia Firestore o JSON de la API y se convierten con mappers. El backend usa modelos Pydantic equivalentes.

## 0. Mapa de colecciones Firestore

```
users/{uid}                          # Perfil (datos mínimos: alias, rol, proveedor; ADR-0026)
rivers/{riverId}                     # Catálogo de ríos
rivers/{riverId}/sectors/{sectorId}  # Sectores/puntos por río (Zona → Sector)
species/{speciesId}                  # Atlas de flora y fauna (referenciado por sector)
water_quality/{riverId}              # Último estado por río (caché del backend)
water_quality/{riverId}/history/{measurementId}
lessons/{lessonId}                   # Lección con steps embebidos, sembrada desde el periódico (ADR-0019)
lessons/{lessonId}/questions/{questionId}
games/{gameId}                       # Metadatos de minijuegos
missions/{missionId}                 # Misiones diarias/semanales/especiales
badges/{badgeId}                     # Catálogo de insignias y reglas de desbloqueo
progress_events/{eventId}            # SOLO backend escribe (ID determinista)
progress/{uid}                       # Resumen de progreso por usuario
progress/{uid}/items/{itemId}        # Detalle por lección/quiz/juego/misión
user_points/{uid}                    # Saldo, nivel, racha (SOLO backend escribe)
user_badges/{uid}/badges/{badgeId}   # Insignias obtenidas (SOLO backend escribe)
quiz_attempts/{attemptId}            # Intentos de quiz (escribe backend al procesar evento)
rankings/{scope}                     # Documento agregado por ámbito (global, aula...)
reports/{reportId}                   # Reportes ciudadanos (crea backend; estados)
publicReports/{publicId}             # Copia pública de los aprobados, sin uid (escribe backend; propuesta, ADR-0035)
notifications/{uid}/items/{notifId}  # Bandeja de notificaciones del usuario
alerts/{yyyymmdd}_{tramo}_{nivel}    # Alertas de crecida (crea backend; propuesta, ADR-0031; tramo `inamhi` = advertencia oficial, ADR-0032)
riverFlows/{tramo}                   # Caudal estimado de cada tramo, el último (escribe backend; propuesta, ADR-0039)
```

## 1. Entidades

Formato: **Responsabilidad · Atributos · ID · Relaciones · Persistencia · Validaciones**.

### User
- **Responsabilidad:** identidad y datos mínimos del usuario (principio de minimización: hay adolescentes de 13 a 17).
- **Atributos** *(desde ADR-0026)*: `uid`, `alias` (regulado, nunca el nombre legal ni el de Google), `role` (`user`|`admin`, ADR-0029), `provider` (`password`|`google.com`), `createdAt`. Sin correo (vive solo en Firebase Auth), sin `ageRange`, `classroomId` ni `neighborhoodId`.
- **ID:** `uid` de Firebase Auth.
- **Relaciones:** 1–1 con `Progress`; 1–N con `Report`, `Notification`.
- **Persistencia:** `users/{uid}`, lo crea `POST /me` al registrarse. El rol vive en custom claims (fuente de verdad para autorización) y se copia aquí solo para UI. Solo su dueño lo lee y nadie lo escribe desde el cliente.
- **Validaciones:** `alias` de 3 a 20 caracteres (letras, números, espacio, `_`, `-`), sin correos, teléfonos ni URLs y fuera de la lista de palabras bloqueadas; solo lo cambia `PATCH /me`. `DELETE /me` borra el usuario y todos sus datos.

### River
- **Responsabilidad:** ficha de un río (Malacatos, Zamora, Jipiro…).
- **Atributos:** `id`, `name`, `shortDescription`, `history`, `imageUrls[]`, `geometry` (polyline GeoJSON simplificada), `status` (`healthy`|`moderate`|`atRisk`), `statusSource` (`official`|`estimated`|`editorial`), `order`.
- **ID:** slug (`malacatos`).
- **Relaciones:** 1–N `Sector/PointOfInterest`; 1–1 `WaterQualityState`.
- **Persistencia:** `rivers/{riverId}`. `status` denormalizado aquí (lo actualiza el backend al refrescar calidad) — justificación: la pantalla de inicio lista ríos con semáforo en 1 lectura.
- **Validaciones:** solo admin escribe; `statusSource` obligatorio (observación §6.3 de requerimientos).
- **Fotos (*propuesta*, [ADR-0033](../adr/0033-fotos-de-los-rios-con-licencia-libre-empaquetadas.md)):** `imageUrls[]` se concreta como `photos[]` en `firebase/seeds/app/rivers.json`, empaquetado en la app y no en Firestore.
  - Cada foto lleva `asset` (`assets/images/img_rio_<id>_<n>.webp`), `alt`, `author`, `license`, `licenseUrl`, `sourceUrl` y opcionalmente `changes`. La primera es la portada.
  - Solo CC0, CC BY o CC BY-SA, ≤ 350 KB y sin EXIF; lo valida `export_app_content.py`.
  - En la app es `River.photos` (`ContentPhoto`, en `core/domain/entities/`); un río sin fotos tiene la lista vacía. Hoy el Zamora no tiene ninguna.

### Sector / PointOfInterest
- **Responsabilidad:** sector urbano o punto de interés sobre el río (los 12 sectores del periódico: Capulí II…Sauces Norte II).
- **Atributos:** `id`, `riverId`, `zone` (`south`|`center`|`north`), `name`, `description`, `location` (lat/lng), `history`, `problems[]`, `waterRelation`, `testimonies[]` (`{author, quote}`), `funFacts[]`, `speciesIds[]`, `imageUrls[]`, `layers` (flags: flood/pollution/landslide…).
- **ID:** slug (`capuli-ii`).
- **Relaciones:** N–1 `River`; N–N `Species`.
- **Persistencia:** subcolección `rivers/{riverId}/sectors/{sectorId}` (el mapa consulta por río; la jerarquía Zona→Sector se resuelve con el campo `zone`).
- **Validaciones:** `location` dentro del bounding box de Loja; solo admin escribe.

### Species (flora/fauna)
- **Responsabilidad:** entrada del atlas biológico.
- **Atributos:** `id`, `commonName`, `scientificName`, `kind` (`flora`|`fauna`), `imageUrl`, `description`.
- **ID:** slug (`faique`).
- **Relaciones:** referenciada por `Sector.speciesIds` (colección raíz para no duplicar la misma especie en varios sectores).
- **Persistencia:** `species/{speciesId}`; solo admin escribe.

### WaterQualityMeasurement
- **Responsabilidad:** una medición de calidad del agua normalizada desde la API externa.
- **Atributos:** `id`, `riverId`, `sectorId?`, `index` (0–100), `status`, `parameters` (mapa libre: pH, turbidez…), `measuredAt`, `source` (`official`|`estimated`|`editorial`), `providerId`.
- **ID:** `{riverId}_{timestamp}`.
- **Relaciones:** N–1 `River`.
- **Persistencia:** último estado en `water_quality/{riverId}` + histórico en subcolección `history`. **Solo el backend escribe** (es caché del proveedor externo); cliente solo lee.
- **Validaciones:** `index` 0–100; `measuredAt` no futura; si la API externa no existe, el backend sirve datos `editorial` del seed.

### Lesson
- **Responsabilidad:** unidad de contenido educativo.
- **Atributos:** `id`, `title`, `riverId?`, `sectorId?`, `coverImageUrl`, `steps[]` (lista ordenada de `LessonStep` embebidos), `difficulty`, `published`, `order`.
- **ID:** slug fijo del seed (`leccion-malacatos-1`), sin «/»: es el `refId` de `lesson_completed` y `quiz_completed`.
- **Origen (ADR-0019):** `firebase/seeds/lessons/`, un archivo por lección con sus preguntas. `export_app_content.py` genera `assets/content/lessons.json` y `seed_firestore.py` lo sube con `schemaVersion`. `published` no existe en el seed: lo sembrado está publicado, y un docente revisa el nivel 1 y las preguntas antes de cargarlo a `prod`.
- **Relaciones:** 1–N `Question` (subcolección); opcional N–1 `River`/`Sector`; referenciada por `Mission` y `Progress`.
- **Persistencia:** `lessons/{lessonId}` con steps **embebidos** (se leen siempre juntos; 1 lectura por lección). Preguntas en subcolección para poder reutilizarlas en trivias sin cargar la lección.
- **Validaciones:** no publicable sin ≥1 step; solo el seed escribe. El exportador comprueba además que el río y el sector existan, que el `order` no se repita y que existan las lecciones que piden las trivias (`app/game_overlay.json`, con preguntas) y los ríos (`app/rivers.json`).
- **En el cliente:** `Lesson` y su proyección para listas `LessonSummary` (`features/learning/domain/entities/lesson.dart`). `published` no llega a la entidad: el DataSource solo trae lecciones publicadas.

### LessonStep (objeto embebido, no colección)
- **Atributos:** `type` (`text`|`image`|`question_block`), `text?` (nivel 1 de lectura), `source?`, `moreInfo?` (nivel 2, "Saber más"; plan §2.2), `imageUrl?`, `altText?` (descripción para el lector de pantalla; obligatoria si `type` es `image`), `questionIds?`. El orden es la posición en `steps[]`.
- **`source` (ADR-0019):** lo que respalda el paso en el periódico: `{sectorId, sectionId, paragraphs?}` o `{page: "home", paragraphs?}`. `moreInfo` no se escribe a mano: el exportador lo arma con esos párrafos.
- **Validaciones:** el tipo determina los campos requeridos. El nivel 1 lleva de 2 a 4 frases de hasta 16 palabras, y su `source` tiene que existir. Cada `questionIds` apunta a preguntas de la lección, y cada pregunta aparece en algún bloque.

### Question
- **Responsabilidad:** pregunta reutilizable (en lección, trivia o misión).
- **Atributos:** `id`, `text`, `type` (`multiple_choice`|`true_false`), `options[]`, `correctIndex`, `feedbackCorrect`, `feedbackWrong`, `difficulty`, `tags[]` (río/sector).
- **ID:** slug fijo del seed (`q-sauce`), único entre todas las lecciones: es el `refId` de `question_answered`, con el que el backend encuentra la pregunta (API_CONTRACTS §3.4). Lo comprueba `export_app_content.py`.
- **`source` (ADR-0019):** una sección o página como en `LessonStep`, o la actividad del periódico de la que sale: `{activityId, questionId?}` (por ejemplo `A5-quiz`).
- **Persistencia:** `lessons/{lessonId}/questions/{questionId}`. En `assets/content/lessons.json` van dentro de su lección, en `questions[]`, y `FirestoreContentSource` las vuelve a juntar al leer Firestore. ⚠️ `correctIndex` es legible por el cliente en v1 (feedback inmediato offline); mitigación: el backend valida las respuestas enviadas (API_CONTRACTS §3.4) y descarta lo que no validó, como "aciertos" o un `score` del cliente; todavía no calcula el puntaje. Ver SECURITY.md §5.
- **Validaciones:** 2–4 opciones; `correctIndex` en rango.
- **En el cliente:** `features/learning/domain/entities/question.dart`; las validaciones (2 a 4 opciones, 2 en verdadero o falso, `correctIndex` en rango) son `assert`. Los datos inválidos los rechaza antes `export_app_content.py`, que además exige las dos retroalimentaciones y un `source` que exista.

### QuizAttempt
- **Responsabilidad:** resultado de un intento de quiz/trivia.
- **Atributos:** `id`, `uid`, `lessonId`, `answers[]` (`{questionId, selectedIndex}`), `score`, `total`, `startedAt`, `finishedAt`.
- **ID:** determinista `{uid}_{lessonId}_{yyyymmdd}` (1 intento puntuable por día) — da idempotencia natural.
- **Relaciones:** N–1 `User`, N–1 `Lesson`.
- **Persistencia:** `quiz_attempts/{attemptId}`; **escribe el backend** al procesar el evento `PreguntaRespondida`/`QuizCompletado` (el score lo calcula el servidor).
- **Validaciones:** `answers` no vacío; `questionId`s pertenecen a la lección.

### Game
- **Responsabilidad:** metadatos de un minijuego (la mecánica vive en el código Flutter).
- **Atributos:** `id`, `name`, `type` (`trivia`|`word_search`|`maze`|`crossword`|`detective`|`catch_trash`), `zone?`, `configJson` (datos del juego: palabras, grilla…), `pointsRule`, `published`.
- **ID:** slug (`sopa-letras-sur`).
- **Persistencia:** `games/{gameId}`; el `configJson` permite agregar niveles sin republicar la app (RNF-09).
- **En el cliente (ADR-0018):** `Game` es la página de una zona y contiene `GameActivity[]`, cada una con su `type` y, si la app usa sus datos, un `GameConfig`: `TriviaConfig(lessonId)` usa las preguntas de esa lección y emite `quiz_completed` con `refId` = `lessonId`; `WordSearchConfig(words, grid)`; `CrosswordConfig(clues)`. Con ADR-0028 (que reemplaza las adaptaciones de ADR-0024) se suman `ClassifyConfig` ("¿Esto se reporta?" y "Mitos y datos": `categories`, `cards` con su `sourceLabel` y `followUp`), `EstimateConfig` ("¿Cuánto crees?": `questions` con `min`, `max`, `step` y `answer`) y `RiverCleanerConfig` (con `timeLimit` y `penalty` del contrarreloj), que salen de `play`. *(propuesta, ADR-0038)* Se suman tres configuraciones más:
  - `BridgeConfig` para "Destapa el puente": `items`, lo que tapa los tres arcos (al menos 6 cosas, con basura y con algo del río; ADR-0044).
  - `DrainConfig` para "Antes de que llegue al río": `categories`, `cards`, y `timePerCard?`.
  - `RiverbankConfig` para "Ribera viva": `stretches`, cada uno con `place`, `problem`, `choices` (con `label`, `isGood` y `explanation`) y `visitor` (la fauna que vuelve).
  - Una tarjeta o una opción puede traer `sourceUrl` además de `sourceLabel`, cuando cita una fuente oficial.

  Una actividad sin configuración no se ofrece. El récord del contrarreloj se guarda en el teléfono por cuenta (`BestScoreRepository`), nunca en Firestore. `GameActivity.difficulty` es `easy` o `medium`. `Game.zone` es opcional solo para las páginas propias de la app (`featured`). `pointsRule` y `published` no llegan al cliente. Código: `features/games/domain/entities/game.dart`; la partida de cada mecánica, en `*_play.dart` de esa carpeta.

### Progress
- **Responsabilidad:** estado de avance del usuario.
- **Atributos (resumen en `progress/{uid}`):** `lessonsCompleted`, `quizzesCompleted`, `gamesCompleted`, `missionsCompleted`, `lastActivityAt`, `streakDays`.
- **Detalle:** `progress/{uid}/items/{itemId}` con `itemType`, `refId`, `completedAt`, `eventId`.
- **ID:** `uid` (resumen); `{itemType}_{refId}` (detalle).
- **Relaciones:** 1–1 `User`; derivado de `ProgressEvent`.
- **Persistencia:** **solo backend escribe** (se actualiza en la misma transacción del evento). Cliente lee con listener.
- **Validaciones:** contadores nunca decrecen; `eventId` referencia al evento que lo causó (trazabilidad).

### ProgressEvent (núcleo compartido)
- **Responsabilidad:** hecho inmutable "el usuario completó X" — el idioma entre módulos.
- **Atributos:** `id` (determinista), `uid`, `type` (`lesson_completed`|`question_answered`|`quiz_completed`|`game_completed`|`mission_completed`|`report_approved`), `refId`, `payload` (ej. respuestas), `clientCreatedAt`, `processedAt`, `pointsAwarded`.
- **ID:** `{uid}_{refId}_{type}` (+ `_{yyyymmdd}` para tipos repetibles por día). **La idempotencia del sistema entero descansa en este ID.**
- **Persistencia:** `progress_events/{eventId}`; **create-only y solo backend**. Cliente: cola local → `POST /events`.
- **Validaciones:** `type` y `refId` existentes; backend rechaza eventos de contenido no publicado o de otro `uid` que el del token.

### UserPoints
- **Responsabilidad:** saldo de puntos, nivel y racha.
- **Atributos:** `uid`, `totalPoints`, `level`, `streakDays`, `lastEventAt`, `updatedAt`.
- **ID:** `uid`.
- **Persistencia:** `user_points/{uid}`; **solo backend** (transacción del motor de puntos). Nivel = función de puntos definida en el backend (no almacenar tabla en cliente).
- **Validaciones:** `totalPoints ≥ 0`; solo incrementos del motor.

### Badge (catálogo)
- **Responsabilidad:** definición de insignia y su regla de desbloqueo.
- **Atributos:** `id`, `name`, `description`, `iconUrl`, `rule` (`{eventType?, count?, pointsThreshold?, refId?}`; *(propuesta, ADR-0036)* o `{level}`, una insignia de hito que se gana al llegar a ese nivel).
- **ID:** slug (`guardian-del-agua`).
- **Persistencia:** `badges/{badgeId}`; solo admin. La regla es dato ⇒ nuevas insignias sin redeploy (el motor la interpreta).

### UserBadge
- **Responsabilidad:** insignia obtenida por un usuario.
- **Atributos:** `badgeId`, `uid`, `unlockedAt`, `eventId` (causa).
- **ID:** `badgeId` dentro de `user_badges/{uid}/badges/`.
- **Persistencia:** **solo backend** (evaluación en la transacción del evento). Documento único por insignia ⇒ no se puede desbloquear dos veces.

### Ranking
- **Responsabilidad:** tabla de posiciones seudonimizada.
- **Atributos:** `scope` (`global`|`classroom:{id}`|`neighborhood:{id}`), `entries[]` (`{alias, avatarId, points, position}` — **sin uid ni datos personales**), `generatedAt`.
- **ID:** `scope`.
- **Persistencia:** `rankings/{scope}` — **un documento agregado** regenerado por el backend (1 lectura por pantalla; amable con cuota Spark).
- **Validaciones:** máx. 50 entries; nunca incluir `uid`.
- **En el cliente (MVP local, ADR-0016):** `features/gamification/domain/entities/ranking.dart`. Mientras no haya cuentas escolares, los demás guardianes son de muestra (`gamification.json`) y la pantalla lo dice.

### Mission
- **Responsabilidad:** reto que combina contenido (misión del día, jornada de limpieza, misión ambiental F3.4).
- **Atributos:** `id`, `title`, `description`, `kind` (`daily`|`weekly`|`special`|`cleanup`), `goal` (`{eventType, count, refId?}`), `rewardPoints`, `startsAt`, `endsAt`, `location?` (jornadas), `published`.
- **ID:** autogenerado (diarias: `daily_{yyyymmdd}`).
- **Relaciones:** referencia lecciones/juegos/sectores vía `goal.refId`.
- **Persistencia:** `missions/{missionId}`; solo admin. El cumplimiento lo evalúa el backend con los eventos (no hay estado de misión escrito por el cliente).
- **En el cliente (ADR-0016):** no hay entidad propia. Cada misión vigente llega calculada por el backend como `MissionStatus` dentro de `PlayerProgress` (`core/domain/entities/player_progress.dart`), con su avance (`current`/`target`) y si se cumplió. En el MVP las define `gamification.json` (decisión D6); todavía no hay jornadas con `location` (Sprint 7).

### Report
- **Responsabilidad:** reporte ciudadano de contaminación (RF-07).
- **Atributos:** `id`, `uid` (u `anonymous: true`), `category` (`trash`|`sewage`|`debris`|`smell`|`flood`|`landslide`), `description`, `location`, `photoUrl` (Cloudinary), `status` (`received`|`in_review`|`approved`|`resolved`|`rejected`), `createdAt`, `moderatedBy?`, `moderatedAt?`.
- **ID:** autogenerado.
- **Persistencia:** `reports/{reportId}`; **crea y modera el backend**. Cliente lee: los suyos (`uid == token.uid`). *(Propuesta, ADR-0035)* Los `approved` y `resolved` no se leen de `reports`, sino de su copia en `publicReports` (capa del mapa).
- **Validaciones:** foto obligatoria salvo categoría `smell`; descripción ≤ 500 chars; moderación solo rol admin/teacher.
- **En el cliente (MVP local, ADR-0016):** `features/reports/domain/entities/report.dart`. La ubicación es el sector elegido (`sectorId`), no coordenadas: no se guarda dónde está el niño. Se guarda en el teléfono en `received`. *(ADR-0023, MVP 2026-12-04)* Con cámara, la foto es obligatoria salvo en `smell` (`reportNeedsPhoto`); `Report.photoPath` es la copia en el teléfono, que en el modo servidor se borra al enviar el reporte.
- **En el backend (propuesta, [ADR-0025](../adr/0025-reportes-en-el-servidor-con-envio-sin-conexion.md)):** `backend/app/schemas/reports.py`.
  - `ReportIn` es el cuerpo de `POST /reports/new`: `id` (lo genera la app), `clientCreatedAt?`, `category`, `sectorId`, `description?` y `photoUrl?`. Rechaza con 422 cualquier campo de más (`uid`, `status`, `createdAt`).
  - `Report` es el documento: `id`, `uid`, `anonymous`, `category`, `sectorId`, `description?`, `photoUrl?`, `status`, `createdAt` (llegada al servidor), `clientCreatedAt?` (cuándo lo hizo el usuario), `moderatedBy?` y `moderatedAt?`.
  - *(Propuesta, [ADR-0034](../adr/0034-historial-del-reporte-y-aviso-por-tema-opaco.md))* `history[]`: `{status, at}` por cada cambio de estado. `POST /reports/new` la arranca con `received`, y `PATCH /admin/reports/{id}` suma un paso solo si el estado cambia. No guarda quién moderó, porque lo lee el autor. Un reporte anterior no la trae: la app arma "Recibido" con `createdAt`.
  - *(Propuesta, [ADR-0035](../adr/0035-capa-publica-de-reportes-aprobados.md))* `publicId?`: uuid4 al azar, que se guarda la primera vez que el reporte pasa a `approved` o `resolved`. Es el ID de su copia en `publicReports`.
  - **ID:** `{uid}_{id}`, no autogenerado. Se crea una sola vez, así que reenviar el mismo reporte no lo duplica.
  - **Diferencias con los atributos de arriba:** `location` pasa a ser `sectorId`, como en el cliente, y el `uid` se guarda siempre, también el del invitado, junto con `anonymous: true`, para que pueda leer los suyos.
  - **Foto:** opcional mientras `PHOTO_UPLOADS_ENABLED` esté apagado; con las fotos encendidas el servicio la exige salvo en `smell` (`ReportIn.needs_photo()`). *(MVP 2026-12-04)* En Cloudinary se llama `reports/{uid}/{id}`, con el `id` del teléfono. Solo la ve la moderación.
  - **Lectura:** cada usuario lee solo los suyos. Los `approved` no se abren a todos, porque el documento trae el `uid` (regla 7). *(Propuesta, ADR-0035)* La capa del mapa lee `publicReports` (abajo).
- **En el cliente, modo servidor (ADR-0025):** `Report` suma `pending` ("Por enviar"), mientras el reporte espera conexión en el teléfono. En la app el `id` es el del teléfono, sin el prefijo `{uid}_`. *(ADR-0034)* Suma `history` (`ReportStatusChange`: `status`, `at`) y `updatedAt`, el último cambio de la moderación.

### PublicReport *(propuesta, [ADR-0035](../adr/0035-capa-publica-de-reportes-aprobados.md))*
- **Responsabilidad:** la capa de reportes aprobados del mapa, sin nada que identifique a quien reportó.
- **Atributos:** `category`, `sectorId`, `status` (`approved`|`resolved`) y `updatedAt` (el `moderatedAt` del reporte). Nunca `uid`, `anonymous`, `description`, `photoUrl` ni el ID del reporte, que empieza por el `uid`.
- **ID:** el `publicId` del reporte (uuid4 al azar).
- **Persistencia:** `publicReports/{publicId}`; **solo la escribe el backend** al moderar: la publica o reescribe en `approved` y `resolved`, y la borra en cualquier otro estado. Borrar el reporte o la cuenta borra la copia. La lee cualquiera con sesión, invitado incluido; nadie la escribe desde la app.
- **En el cliente:** `features/map/domain/public_report.dart`. El mapa lee hasta 200, los más recientes primero, y se salta los documentos con otra forma o categoría.

### Notification
- **Responsabilidad:** notificación persistida en la bandeja del usuario (además del push FCM).
- **Atributos:** `id`, `uid`, `type` (`reminder`|`achievement`|`report_status`|`alert`), `title`, `body`, `read`, `createdAt`, `refId?`.
- **ID:** autogenerado.
- **Persistencia:** `notifications/{uid}/items/{notifId}`; escribe backend; cliente solo puede marcar `read`.

## 2. Diagrama de relaciones

```mermaid
erDiagram
    USER ||--|| USER_POINTS : "1-1"
    USER ||--|| PROGRESS : "1-1"
    USER ||--o{ USER_BADGE : gana
    USER ||--o{ PROGRESS_EVENT : emite
    USER ||--o{ QUIZ_ATTEMPT : realiza
    USER ||--o{ REPORT : crea
    USER ||--o{ NOTIFICATION : recibe
    RIVER ||--o{ SECTOR : contiene
    RIVER ||--|| WATER_QUALITY : "estado actual"
    WATER_QUALITY ||--o{ MEASUREMENT : historial
    SECTOR }o--o{ SPECIES : exhibe
    LESSON ||--o{ QUESTION : contiene
    LESSON }o--o| RIVER : "sobre (opcional)"
    QUIZ_ATTEMPT }o--|| LESSON : "de"
    MISSION }o--o| LESSON : referencia
    MISSION }o--o| GAME : referencia
    MISSION }o--o| SECTOR : referencia
    PROGRESS_EVENT }o--|| PROGRESS : actualiza
    PROGRESS_EVENT }o--|| USER_POINTS : alimenta
    BADGE ||--o{ USER_BADGE : "instancia de"
```

## 3. Denormalizaciones permitidas (y su justificación)

| Dato duplicado | Dónde | Por qué | Quién lo mantiene |
|---|---|---|---|
| `River.status` | `rivers/{id}` (origen: `water_quality`) | Pantalla de inicio: lista con semáforo en 1 lectura | Backend, al refrescar calidad |
| `Ranking.entries[].alias/avatarId` | `rankings/{scope}` (origen: `users`) | Ranking en 1 lectura y sin exponer `users` a otros | Backend, al regenerar ranking |
| `Progress` (contadores) | `progress/{uid}` (derivable de eventos) | Evitar contar eventos en cada apertura de perfil | Backend, transacción del evento |
| `User.role` | `users/{uid}` (origen: custom claims) | Mostrar rol en UI sin decodificar token | Backend, al asignar rol |

Cualquier otra duplicación requiere justificarse aquí vía PR.

## 4. PROPUESTA (pendiente de aprobación de los 3): contenido editorial del periódico

> Estado: **borrador, no aprobado**. Cambia el contrato de datos, así que requiere el PR aprobado por Cody, Josué y Alberto. Ya está cargado en `guardianes-del-rio-dev` (seed de `firebase/seeds/`, script `backend/scripts/seed_firestore.py`) solo para poder desarrollar contra datos reales. Esquema completo en `firebase/seeds/README.md`.

### Colecciones nuevas

| Colección | ID | Contenido | Escribe | Lee |
|---|---|---|---|---|
| `zones/{zoneId}` | `sur`, `centro`, `norte` | `order`, `code`, `name`, `title`, `rivers[]`, `sectorIds[]`, `gameId` | Solo backend/seed | Usuario autenticado |
| `sectors/{sectorId}` | `A1`…`A4`, `B1`…`B3`, `C1`…`C6` | `zoneId`, `order`, `name`, `headline`, `rivers[]`, `sections[]`, `news[]`, `services` (`coverage`, `proximity[]`, `landmarks[]`), `species[]` (embebidas), `testimonies[]`, `source.pages[]` + campos opcionales por sector | Solo backend/seed | Usuario autenticado |
| `games/{gameId}` | `A5`, `B4`, `C7` y `GDR` (propio de la app, ADR-0024 y ADR-0028) | `zoneId` (falta solo si `featured`), `title`, `activities[]` (`type` ∈ quiz, word_search, crossword, true_false, river_cleaner, report_check, myth_or_fact, estimate, comic, story, joke, fun_fact; open_questions, maze, spot_the_errors, match_lines y visual_challenge siguen en el seed del periódico, pero se retiran en el overlay y no se suben; `requiresImage`; `enabled?`, que escribe solo `PATCH /admin/games/activities/{id}` y vale `true` si falta, ADR-0029), `closingPhrase?` | Solo backend/seed | Usuario autenticado |
| `content/{docId}` | `home`, `about` | Textos de inicio y créditos del periódico | Solo backend/seed | Usuario autenticado |
| `lessons/{lessonId}` y `lessons/{lessonId}/questions/{questionId}` | `leccion-malacatos-1`… · `q-sauce`… | La forma de §1 (`Lesson`, `LessonStep` y `Question`), con `source` y `schemaVersion`; sale de `firebase/seeds/lessons/` (ADR-0019) | Solo backend/seed | Usuario autenticado |

Todos los documentos llevan `updatedAt` (timestamp del servidor). `dataQuality` (notas internas de revisión) **nunca se sube**.

### Conflictos con este documento a resolver antes de aprobar

1. **Sector:** §1 lo define como subcolección `rivers/{riverId}/sectors/{sectorId}` con ID slug (`capuli-ii`) y `zone` ∈ `south|center|north`. La propuesta lo deja en una colección `sectors` de primer nivel con ID del periódico (`A1`) y `zoneId` ∈ `sur|centro|norte`, porque un sector puede tocar varios ríos (`rivers[]`). Hay que elegir uno y actualizar §0, §1 y §2. El enum `Zone` del cliente (`core/domain/entities/zone.dart`) ya usa los IDs `sur`, `centro` y `norte` del seed; si se elige §1, solo cambia ese mapeo.
2. **Game (dueño: Josué):** §1 define `games/{gameId}` con `name`, `type`, `configJson`, `pointsRule`, `published`. Los juegos del periódico son "páginas de actividades" (`activities[]`) sin `pointsRule` ni `published`. Opciones: (a) unificar el esquema agregando `activities[]`, `pointsRule` y `published`, o (b) renombrar los editoriales (ej. `zone_activities`). El cliente ya sigue la opción (a) en su forma (ADR-0018, en revisión); `pointsRule` y `published` siguen sin definirse.
3. **Species:** §1 tiene una colección `species` con N–N hacia Sector (`speciesIds[]`); la propuesta embebe las especies en cada sector. Se puede extraer a `species` más adelante si hace falta reutilizarlas.
4. **Reglas:** `firebase/firestore.rules` de esta rama solo cubre estas 4 colecciones (lectura autenticada, sin escritura). La matriz completa de SECURITY.md §3 sigue pendiente.
5. **Privacidad (LOPDP / regla 7):** los testimonios de menores de B2 y C3 van con alias y `ageRange`, sin nombre ni edad exacta. Falta recargar `dev`, que todavía guarda la versión anterior.

## 5. PROPUESTA (2026-11-19): contenido con la forma de la app, progreso y configuración

> Estado: **borrador, no aprobado** (ADR-0021 y ADR-0022). Cambia el contrato de datos, así que requiere el PR aprobado por los tres.

### Contenido que lee la app

| Colección | Qué cambia |
|---|---|
| `sectors/{sectorId}` | Se sube el mismo documento que genera `export_app_content.build_all()`: textos de nivel 1 y ubicación del overlay, testimonios sin edades y con solo el nombre de pila de los adultos, sin `dataQuality`. Lleva `schemaVersion`. |
| `games/{gameId}` | Igual: actividades con el texto del overlay y la lección de cada trivia, sin las respuestas de los quizzes del periódico. Lleva `schemaVersion` (2 desde ADR-0024, 3 desde ADR-0028 y 4 desde ADR-0038, en propuesta). Del overlay se suman `difficulty` (`easy` o `medium`) e `instructions` cuando reemplaza la del periódico; una actividad marcada `retired` no se sube. La página `GDR` (de `app/app_games.json`) va sin `zoneId`, con `featured: true` y los datos de cada reto en `play`: `categories[]` (`id`, `label`, `icon`), `cards[]` (`text`, `answer`, `explanation`, `source`, `sourceLabel`) y `followUp?` para clasificar; `questions[]` (`prompt`, `unit`, `min`, `max`, `step`, `answer`, `explanation`, `source`, `sourceLabel`) para estimar; o `goal`, `items[]`, `timeLimitSeconds?` y `penaltySeconds?` del Limpiador. *(propuesta, ADR-0038)*:<br>• **"Destapa el puente":** `goal`, `capacity`, `travelSeconds`, `timeLimitSeconds?` e `items[]` (`name`, `icon` y `trash`), con `explanation` y un `source` del reto entero.<br>• **"Antes de que llegue al río":** `categories[]` y `cards[]` como en clasificar, con `icon` en cada tarjeta, y `secondsPerCard?`.<br>• **"Ribera viva":** `stretches[]` con `place`, `problem`, `visitor` (`message` e `icon`) y `choices[]` (`label`, `good`, `explanation`, `icon` y `source`).<br>`source` tiene la forma de las lecciones (ADR-0019) o, desde ADR-0038, `{externalId}`, que apunta a `firebase/seeds/app/external_sources.json`: el registro de fuentes oficiales, solo https de `*.gob.ec` o `faolex.fao.org`, con `checked` y `supports`. El exportador valida que la fuente exista y agrega `sourceLabel` y, si es oficial, `sourceUrl`. El registro no se sube a Firestore. |
| `config/flood_watch` *(ADR-0031)* | Tramos y umbrales de las alertas de crecida, desde `firebase/seeds/app/flood_watch.json`: `enabled`, `horizonHours` (72), `source` (atribución de GEOGLOWS), `thresholdMethod` y `reaches[]` con `id` (sin `_` ni `/`), `riverId`, `label`, `geoglowsRiverId` (el `LINKNO`), `sectorIds` y `thresholds` (`watch` y `warning`, en m³/s, periodos de retorno de 2 y 5 años). *(ADR-0032)* `official` opcional: `enabled`, `provider: "inamhi-cap"`, `source` (atribución), `pushMinSeverity` (`Severe`) y `points[]` con `sectorId`, `lat` y `lon` (el `anchor` de los 11 sectores de los tramos en `sector_overlay.json`). Solo lo escribe el seed y solo lo lee el backend. *(ADR-0039)* El exportador saca de aquí `assets/content/flow_reaches.json`, con los mismos tramos y umbrales, para el modo local. |
| `config/gamification` | Reglas provisionales de Gotas XP (D6): puntos por tipo, niveles, insignias y misiones; *(propuesta, ADR-0036)* cada nivel con `description`, y `repeatCap` (`{daily, eventTypes}`: repetir esos tipos suma hasta `daily` Gotas XP por día); *(ADR-0027)* `contentRewards`, el contenido que da Gotas XP la primera vez que se consulta (`{refId: contentType}`, derivado de `priority: high` en los seeds de ríos y sectores y de `ecoPriority: high` en los ríos). Solo lo escribe el seed y solo lo lee el backend. |

La app usa el contenido empaquetado si algún documento no trae el `schemaVersion` esperado. La constante vive en `export_app_content.py`.

### Progreso

| Documento | Campos |
|---|---|
| `progress_events/{id}` | `uid`, `type`, `refId`, `payload` (*(propuesta, ADR-0022)* en los eventos de lecciones, solo lo que validó el backend: API_CONTRACTS §3.4), `clientCreatedAt`, `day` (yyyymmdd, hora de Ecuador), `points`, `processedAt` y `source: "server"` en los que registra el backend (`report_approved`, ADR-0030). Create-only: el ID determinista es la idempotencia. También guarda los `mission_completed` derivados. |
| `progress/{uid}` | `state`: `totalPoints`, `counts` (eventos por tipo), `refs` (`refId` distintos por tipo), `streak` (`lastDay`, `run`), `missions` (por regla: `window` y `count`) y *(propuesta, ADR-0036)* `repeat` (`day`, `points`: lo usado del tope ese día). Además, el resumen con la forma de `PlayerProgress`: `totalPoints`, `level` (`number`, `name`, `minPoints`, `nextMinPoints` y *(ADR-0036)* `description`), *(ADR-0036)* `levels[]` (`number`, `name`, `minPoints`, `description`) y `repeats` (`earnedToday`, `dailyCap`, `eventTypes`), `streakDays`, `lessonsCompleted`, `quizzesCompleted`, `gamesCompleted`, `missionsCompleted`, `badges[]`, `missions[]` y `computedAt`. Solo lo escribe el backend; lo lee el propio usuario. |

### Alertas de crecida (ADR-0031, propuesta)

`alerts/{yyyymmdd}_{tramo}_{nivel}`: `reachId`, `riverId`, `label`, `sectorIds`, `level` (`watch` o `warning`), `peakFlow` (m³/s), `peakAt`, `threshold`, `unit: "m3/s"`, `source: "geoglows"`, `modelled: true`, `createdAt`, `expiresAt` (12 horas después del pico) y `pushedAt` (`null` hasta que FCM acepta el aviso; la pasada siguiente reintenta). La fecha del ID es la del pico pronosticado, en hora de Ecuador. Create-only: el ID es la idempotencia, así que el mismo pico visto en varias pasadas no duplica. No lleva ningún dato personal. La lee cualquiera con sesión; solo la crea el backend.

*(ADR-0032)* `alerts/{yyyymmdd}_inamhi_{nivel}`, una advertencia oficial del INAMHI que cubre algún sector de Loja (el día es el de inicio, en hora de Ecuador; una por día, la de mayor severidad): `source: "inamhi"`, `official: true`, `modelled: false`, `issuer`, `capId`, `sentAt`, `label` (titular), `event`, `severity` (`Moderate` → `watch`; `Severe` o `Extreme` → `warning`), `level`, `areaDesc`, `instruction`, `url` (PDF oficial, https o `null`), `sectorIds` (los sectores dentro del polígono), `startsAt`, `expiresAt` (el `expires` del INAMHI), `createdAt`, `notify` (si suena, desde `pushMinSeverity`) y `pushedAt`. Sin campos de caudal.

### Caudal estimado (ADR-0039, propuesta)

`riverFlows/{tramo}`: `reachId`, `riverId`, `label`, `sectorIds`, `order` (de aguas arriba a aguas abajo), `times[]` y `flows[]`, `thresholds` (`watch` y `warning`, los de `config/flood_watch`), `unit: "m3/s"`, `source: "geoglows"`, `modelled: true` y `updatedAt` (cuándo se consultó).

- **`times[]` y `flows[]` van en paralelo:** un punto cada 3 horas, desde el último que ya pasó hasta 72 horas después, con la mediana en m³/s. Son dos listas porque Firestore no admite una lista de listas.
- **Un documento por tramo:** cada pasada lo reemplaza, así que repetirla no duplica. No hay historial, porque nada lo usa.
- No lleva ningún dato personal. La lee cualquiera con sesión; solo la escribe el backend.

### Tótems (ADR-0009, D1 sin aprobar)

`totems/{totemId}`: `sectorId`, `title`, `active` y `rewardPoints` (dato de configuración, D6). Lo escribe el backend o el seed; lo lee quien tenga sesión. Evento `totem_scanned` con ID `{uid}_{totemId}_totem_scanned`.
