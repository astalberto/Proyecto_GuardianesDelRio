# Seed de contenido editorial — Guardianes del Río

Contenido del *Periódico General "Alojario" — Taller de proyectos urbano arquitectónicos II* (1.ª edición, enero 2026), estructurado para Firestore.

**Verificado contra el PDF original (56 páginas)**: textos, cifras, tablas de servicios, especies, testimonios y juegos se compararon página por página. También se transcribió el texto que solo estaba dentro de infografías (testimonios de C1 y C6, notas de evolución urbana de B1, globos de diálogo, etc.).

**Sin imágenes del periódico**: la app no usa sus fotos ni sus ilustraciones (son adaptadas de RTU, La Hora y Hora 32), así que el seed no tiene campos de imagen ni pies de foto. Las actividades que dependen de un dibujo se marcan con `requiresImage: true` para que la app las oculte o las adapte. Las fotos de los ríos son otra cosa: tienen licencia libre, son de Wikimedia Commons y van en `app/rivers.json` (ADR-0033, ver "Capa de la app").

## Archivos → colecciones

| Archivo | Colección / doc | ID del documento |
|---|---|---|
| `zones.json` (array) | `zones/{id}` | `sur`, `centro`, `norte` |
| `sectors/*.json` | `sectors/{id}` | `A1`…`A4`, `B1`…`B3`, `C1`…`C6` |
| `games.json` (array) | `games/{id}` | `A5`, `B4`, `C7` |
| `home.json` | `content/home` | `home` |
| `about.json` | `content/about` | `about` |
| `lessons/*.json` | `lessons/{id}` y `lessons/{id}/questions/{id}` | `leccion-malacatos-1`… · `q-sauce`… |

Los IDs son fijos para que el seed sea idempotente (`set()` sobrescribe en lugar de duplicar).

## Capa de la app (`app/`)

`app/` guarda lo que el periódico no trae: ubicación y textos de nivel 1 de cada sector, ríos con sus fotos (`photos[]`: asset, texto alternativo, autor, licencia CC0, CC BY o CC BY-SA y fuente; ADR-0033), trazado (OpenStreetMap), reglas provisionales de Gotas XP y, en `game_overlay.json`, los textos de los Retos, la lección de cada trivia, la dificultad y `retired` en las actividades del periódico que la app ya no ofrece (ADR-0028). `app_games.json` trae los retos propios de la app, aparte del periódico: "¿Esto se reporta?", "Mitos y datos", "¿Cuánto crees?" y el Limpiador de Ríos. Cada tarjeta y pregunta cita su `source` en el periódico, con la forma de las lecciones. `flood_watch.json` trae los tramos y los umbrales de la vigilancia de crecidas (ADR-0031): `seed_firestore.py` lo sube a `config/flood_watch`, y el exportador saca de ahí `flow_reaches.json`, con lo que la app necesita para pedir el caudal en el modo local (ADR-0039). **No se sube tal cual**: `backend/scripts/export_app_content.py` la combina con este seed y genera `guardianes_del_rio/assets/content/` (ADR-0015), y `seed_firestore.py` sube a Firestore esa misma forma de `sectors`, `games` y `lessons`, con `schemaVersion`, más las reglas en `config/gamification` (ADR-0021).

## Lecciones (`lessons/`)

Una lección por archivo, con sus preguntas en `questions[]` (ADR-0019). Las escribe Josué y las revisa un docente antes de `prod`:

- **Pasos de texto:** traen el nivel 1, de 2 a 4 frases de hasta 16 palabras, y un `source`. Ese `source` es la sección del periódico que lo respalda, `{sectorId, sectionId, paragraphs?}`, o la portada, `{page: "home", paragraphs?}`. El "Saber más" no se escribe: el exportador lo arma con esos párrafos.
- **Preguntas:** traen `correctIndex`, las dos retroalimentaciones y un `source`. El `source` puede ser también la actividad del periódico de la que salen, `{activityId, questionId?}`.
- **Bloques:** un paso `question_block` dice qué preguntas van y en qué orden.
- **En Firestore:** cada pregunta queda en `lessons/{id}/questions/{questionId}`.

## Esquema de `sectors/{id}`

Campos comunes:

| Campo | Tipo | Notas |
|---|---|---|
| `id`, `zoneId`, `order`, `name`, `headline` | string / int | `zoneId` ∈ `sur`, `centro`, `norte` |
| `rivers` | string[] | `malacatos`, `zamora`, `jipiro` |
| `sections[]` | map[] | `id`, `title`, opcionales `kicker`, `subtitle`, `paragraphs[]`, `items[]`, `issues[]`, `comic[]`, `areas[]`, `places[]` |
| `news[]` | map[] | `headline`, `body` (nullable), `source` (nullable) |
| `services.coverage` | map<bool> | `sewerage`, `drinkingWater`, `wasteCollection`, `electricity` |
| `services.proximity[]` | map[] | `service` (enum), `label`, `walkMin`, `driveMin`. **`0.5` = "menos de 1 minuto"** |
| `services.landmarks` | string[] | Lugares de referencia que aparecen en los mapas |
| `species[]` | map[] | `commonName`, `scientificName` (nullable), `kind` ∈ `flora`/`fauna`, `origin` ∈ `nativa`/`introducida`/`cultivada`/null, opcional `heightM` |
| `testimonies[]` | map[] | `author` (nullable), `age` (nullable), `quote`, opcionales `role`, `topic`. **Menores de edad:** `author` es un alias y, en lugar de `age`, va `ageRange` (`child` o `teen`) |
| `dataQuality.needsReview` | string[] | Pendientes a verificar con el equipo de arquitectura. **No mostrar en la app.** |
| `source.pages` | string[] | Código de página del periódico |

Campos que solo aparecen en algunos sectores (según lo que trae el periódico):

`urbanEvolution[]` (`year`, `builtPct`, `openPct`, `note`), `crossSections[]` (`id`, `name`, `elements[]`, `heightM`, `note`), `slopes[]`, `hydrology[]`, `protectionMargins[]`, `walkingRadii[]`, `problemMap[]`, `streams[]`, `affectedZones[]`, `landUse[]`, `landUseUnits[]`, `landUseLegend[]`, `landCoverLegend[]`, `greenAreaTypes[]`, `stats[]`, `perceptionStats[]`, `sensoryPerceptions[]`, `habitatPerceptions[]`, `activities[]`, `waterLevelStates[]`, `pressClippings[]`, `population[]`, `rainfallEvent`, `waterTreatment`, `firstPerceptions[]`, `mapLegend[]`, `issues[]`, `reportage`.

Enum `service`: `market`, `health_center`, `public_high_school`, `private_high_school`, `public_school`, `bus_stop`, `city_center`, `restaurant`, `church`.

## Esquema de `games/{id}`

`activities[]` con `type` ∈ `quiz`, `word_search`, `crossword`, `true_false`, `open_questions`, `maze`, `spot_the_errors`, `match_lines`, `visual_challenge`, `comic`, `story`, `joke`, `fun_fact`.

- `word_search.grid`: filas del tablero tal como están en el periódico. Se comprobó por código que todas las palabras aparecen en cada tablero.
- `crossword.clues[].answer`: deducidas de las letras impresas en el crucigrama.
- `quiz`: el periódico no trae respuestas; `correctOptionId` es una inferencia y `null` cuando no hay una opción claramente correcta.
- `requiresImage: true`: la actividad depende de una ilustración (laberinto, encuentra los errores, une con líneas, reto visual).

## Pendientes principales de revisión

1. **Menores de edad**: sus testimonios en B2 y C3 ya van con alias y rango de edad (LOPDP). Los validadores rechazan una edad exacta menor de 18. `dev` se recargó con los alias el 2026-12-03.
2. Tablas de proximidad repetidas en el original: **C6 = B2** y **C5 = C2**. Además, C5 y C6 se contradicen en la cobertura de servicios del mismo barrio.
3. Errores que están en el propio periódico y se dejaron tal cual: B2 dice "río Zamora y río Catamayo"; C4 habla del "río Malacatos" en Motupe y Comil; la población de C1 parece ser la de toda la ciudad.
4. Quiz A5, pregunta 2: ninguna opción es claramente correcta.
5. C4: Cicuta y Ricino son plantas tóxicas; conviene advertirlo en una app para niños.
6. C5: el enlace `reportage.moreInfoUrl` sale de un código QR del periódico; verificar que siga activo.
