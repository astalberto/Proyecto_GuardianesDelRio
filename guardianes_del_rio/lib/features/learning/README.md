# learning — Lecciones y trivias

**Dueño:** Josué · **Historias:** F1.4 (motor de lecciones), F1.5 (carga de contenido), F2.4 (trivia); emite los eventos de F2.1 · **Requerimientos:** RF-03, RF-06.

| Capa | Piezas |
|---|---|
| `domain/` | `Lesson`, `LessonSummary`, `ExploreSection` (las lecciones de una zona, con el sector de cada una), `LessonStep` (texto en dos niveles, imagen, bloque de preguntas), `Question`, `Quiz`, `QuizSubmission`, `QuizResult`, `RewardSummary` (suma lo que respondió cada evento) · contratos `LessonRepository` y `QuizRepository` · `GetExploreSectionsUseCase` (Explora por zona, de sur a norte, con los sectores del `RiverRepository` de `core/`), `GetLessonUseCase`, `GetQuizUseCase`, `AnswerQuestionUseCase` (`question_answered`), `SubmitQuizUseCase` (`quiz_completed` con las respuestas crudas) y `CompleteLessonUseCase` (`lesson_completed`) |
| `data/` | `LessonRepositoryImpl` y `lesson_mappers.dart`: leen las lecciones del `ContentSource` de `core/`, ya sea `assets/content/lessons.json` o Firestore, con las preguntas en `lessons/{id}/questions` ([ADR-0019](../../../../docs/adr/0019-lecciones-como-coleccion-sembrada-desde-el-periodico.md)) · `QuizRepositoryImpl`, que emite por `ProgressEventRepository` de `core/` (ADR-0016); sin conexión, en el modo servidor, la trivia queda `pending` |
| `presentation/` | `ExploreScreen` ("Tu avance" y la tabla de lecciones, ADR-0041 y E-14) · `LessonScreen` + `LessonViewModel` · `TriviaScreen` + `TriviaViewModel` · `TriviaResultScreen` (lee `lastQuizOutcomeProvider`) · `AnswerOptions`, `AnswerFeedback`, `RewardHeroCard`, `AchievementsCard` · `LessonTable` (`lesson_table.dart`: todas las lecciones numeradas, por zona, con su sector y su dificultad) · `KeepLearningCard` ("Sigue aprendiendo" de Inicio, que pone el router) |
| Composición | `learning_providers.dart` (ADR-0012) |

**Rutas:** `/inicio/explora` · `/inicio/explora/lecciones/:lessonId` · `/jugar/trivia/:quizId` · `/jugar/resultado/:quizId` (el `quizId` es el `lessonId`). El resultado es hermano de la trivia: "atrás" vuelve a Jugar.

**Reglas que respeta:** la app nunca calcula puntos; el resultado muestra lo que respondió el backend: el simulado en el modo local o `POST /events` en el modo servidor. Si la trivia quedó pendiente, el resultado lo dice y se envía sola al volver la conexión. Repetir una trivia o una lección no suma y la pantalla explica por qué. La trivia no tiene tiempo ni vidas (TRAZABILIDAD.md, desviación 22).

**Contenido:** las 7 lecciones y sus 21 preguntas se escriben en `firebase/seeds/lessons/`, nunca en Dart. Cada paso cita la sección del periódico que lo respalda, y el "Saber más" es ese texto, que arma `export_app_content.py`. Para agregar una lección: un archivo nuevo ahí y `python backend/scripts/export_app_content.py`, que rechaza referencias inexistentes, frases de nivel 1 largas y preguntas cuyo ID ya está en otra lección. Si la lección lleva misión, va en `firebase/seeds/app/gamification.json`. En los tests, `test/helpers/packaged_lessons.dart` da las lecciones reales.

**Siguiente:** la revisión docente del nivel 1 y las preguntas, que el backend valide el `refId` de las lecciones y recalcule la trivia (ADR-0022), y el botón "Escuchar" (F4.4).

Estado y pruebas: [docs/TRAZABILIDAD.md](../../../../docs/TRAZABILIDAD.md) §3.
