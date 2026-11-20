# ADR-0019: Lecciones como colección sembrada desde el periódico

- **Estado:** Aceptada por Josué (2026-11-20) e implementada en la rama `feature/learning-lecciones-seed`. Propuesta el 2026-11-19. Cambia el modelo `Lesson` de DATA_MODEL.md, así que falta la aprobación de Cody y Alberto.
- **Contexto:**
  - El diseño de estandarización del modelo de contenido (premisa P3, 2026-11-17, citada en TODOS.md) dice que una lección es una vista sobre las `sections[]` de un sector y que `lessons/{id}` con `steps[]` escritos a mano no se construye.
  - El código hace lo contrario: `Lesson` trae pasos embebidos (`TextStep` en dos niveles, `ImageStep`, `QuestionBlockStep`) detrás de `LessonRepository`, y `FakeLessonRepository` tiene tres lecciones y ocho preguntas escritas a mano, sin revisión docente. `TriviaConfig(lessonId)` y `quiz_completed` usan el `lessonId` como `refId`, y `rivers.json` y `game_overlay.json` apuntan a esas lecciones.
  - La vista sobre `sections[]` ya existe: es la sección "Del periódico" de la ficha de sector (`features/rivers/presentation/screens/sector_detail_screen.dart`).
- **Decisión:**
  1. Las lecciones siguen siendo una colección propia (`lessons/{id}`, con sus preguntas en `lessons/{id}/questions`). El contrato `LessonRepository` y la entidad `Lesson` no cambian.
  2. Cambia de dónde salen: se escriben como datos en `firebase/seeds/lessons/`, no en Dart.
  3. Cada paso de texto trae su nivel 1, escrito para la lección (2 a 4 frases cortas, plan §2.2), y una referencia `{sectorId, sectionId}` a la sección del periódico que lo respalda. El nivel 2 ("Saber más") se arma al exportar o sembrar con el texto de esa sección: el periódico no se copia a mano.
  4. Cada pregunta trae `correctIndex` y cita la sección que la respalda.
  5. Una lección puede recorrer varios sectores, como `leccion-inundaciones-1`: el `sectorId` de la lección es opcional y cada paso lleva su referencia.
  6. `export_app_content.py` valida que las referencias existan, que cada frase de nivel 1 tenga como máximo 16 palabras (la regla que ya aplica a los resúmenes de sector) y que los `lessonId` de `game_overlay.json` y `rivers.json` existan.
  7. Un docente revisa el nivel 1 y las preguntas antes de cargarlas a `prod` (plan §2.2).
- **Alternativas descartadas:**
  - **Vista pura sobre `sections[]` (P3).**
    - Repetiría la ficha de sector.
    - `sections[]` es prosa para adultos, sin nivel 1, y el plan §2.2 exige dos niveles.
    - Los sectores no traen preguntas con `correctIndex`, y las respuestas del quiz del periódico no se exportan (ADR-0018).
    - Las lecciones temáticas cruzan sectores.
    - `lesson_completed` y `quiz_completed` perderían un `refId` propio.
  - **Lecciones escritas a mano, en Dart o en Firestore (lo de hoy):** son una tercera copia del periódico, sin rastro de la fuente ni validación.
- **Implementación (2026-11-20):**
  - **Seed:** las tres lecciones y sus ocho preguntas están en `firebase/seeds/lessons/`, un archivo por lección. `FakeLessonRepository` se borró de `lib/`.
  - **Qué se puede citar:** el periódico no trae todo en los sectores, así que `source` admite tres formas:
    - una sección de sector: `{sectorId, sectionId, paragraphs?}`. `paragraphs` elige párrafos para que el "Saber más" no sea la sección entera;
    - la portada: `{page: "home", paragraphs?}`. De ahí salen las seis causas de las inundaciones;
    - solo en las preguntas, una actividad de juego: `{activityId, questionId?}`, como el quiz de A5 o el verdadero o falso de C7.
  - **Nivel 1:** de 2 a 4 frases de hasta 16 palabras.
  - **Paso de preguntas:** se llama `question_block`, como en DATA_MODEL.
  - **App:** las lee `LessonRepositoryImpl` desde el `ContentSource`, igual que los juegos: lo empaquetado (`assets/content/lessons.json`) o Firestore, donde las preguntas viven en `lessons/{id}/questions`.
  - **Reglas:** `lessons` y su subcolección tienen sus reglas y las tres pruebas de las colecciones editoriales.
- **Consecuencias:**
  - El "Saber más" pasa a ser el texto del periódico, de 33 a 95 palabras por paso. Antes era un resumen escrito a mano.
  - Entra en ADR-0014 y en la reescritura de DATA_MODEL: cada paso de `Lesson` y cada `Question` ganan su `source`.
  - Con las lecciones en Firestore, el backend podrá validar el `refId` de `lesson_completed` y `quiz_completed` y recalcular el puntaje de la trivia, algo que hoy no puede (ADR-0022).
