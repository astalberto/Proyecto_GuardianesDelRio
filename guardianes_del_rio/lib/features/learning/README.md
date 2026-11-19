# learning — Lecciones y trivias

**Dueño:** Josué · **Historias:** F1.4 (motor de lecciones), F1.5 (carga de contenido), F2.4 (trivia); emite los eventos de F2.1 · **Requerimientos:** RF-03, RF-06.

| Capa | Piezas |
|---|---|
| `domain/` | `Lesson`, `LessonSummary`, `LessonStep` (texto en dos niveles, imagen, bloque de preguntas), `Question`, `Quiz`, `QuizSubmission`, `QuizResult`, `RewardSummary` (suma lo que respondió cada evento) · contratos `LessonRepository` y `QuizRepository` · `GetLessonsUseCase`, `GetLessonUseCase`, `GetQuizUseCase`, `AnswerQuestionUseCase` (`question_answered`), `SubmitQuizUseCase` (`quiz_completed` con las respuestas crudas) y `CompleteLessonUseCase` (`lesson_completed`) |
| `data/` | `FakeLessonRepository` (3 lecciones y 8 preguntas del periódico, aún sin revisión docente) · `QuizRepositoryImpl`, que emite por `ProgressEventRepository` de `core/` (ADR-0016); sin conexión, en el modo servidor, la trivia queda `pending` |
| `presentation/` | `ExploreScreen` · `LessonScreen` + `LessonViewModel` · `TriviaScreen` + `TriviaViewModel` · `TriviaResultScreen` (lee `lastQuizOutcomeProvider`) · `AnswerOptions`, `AnswerFeedback`, `RewardHeroCard`, `AchievementsCard`, `LessonCard` |
| Composición | `learning_providers.dart` (ADR-0012) |

**Rutas:** `/inicio/explora` · `/inicio/explora/lecciones/:lessonId` · `/jugar/trivia/:quizId` · `/jugar/resultado/:quizId` (el `quizId` es el `lessonId`). El resultado es hermano de la trivia: "atrás" vuelve a Jugar.

**Reglas que respeta:** la app nunca calcula puntos; el resultado muestra lo que respondió el backend: el simulado en el modo local o `POST /events` en el modo servidor. Si la trivia quedó pendiente, el resultado lo dice y se envía sola al volver la conexión. Repetir una trivia o una lección no suma y la pantalla explica por qué. La trivia no tiene tiempo ni vidas (TRAZABILIDAD.md, desviación 22).

**Siguiente:** leer lecciones y preguntas de Firestore (F1.5), el botón "Escuchar" (F4.4) y la revisión docente de los textos.

Estado y pruebas: [docs/TRAZABILIDAD.md](../../../../docs/TRAZABILIDAD.md) §3.
