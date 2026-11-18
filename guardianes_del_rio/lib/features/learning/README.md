# learning — Lecciones y quizzes

**Dueño:** Josué · **Historias:** F1.4 (motor de lecciones), F1.5 (carga de contenido), F2.4 (quizzes); emite eventos de F2.1 · **Requerimientos:** RF-03, RF-06.

| Capa | Piezas |
|---|---|
| `domain/` | `Lesson`, `LessonSummary`, `LessonStep` (texto en dos niveles, imagen, bloque de preguntas), `Question`, `QuizSubmission`, `QuizResult` · contratos `LessonRepository` y `QuizRepository` · `GetLessonsUseCase` |
| `data/` | `FakeLessonRepository` (3 lecciones y 8 preguntas del periódico, aún sin revisión docente) y `FakeQuizRepository` (imita el `duplicate` del backend) |
| `presentation/` | `ExploreScreen` + `ExploreViewModel` + `LessonCard` |
| Composición | `learning_providers.dart` (ADR-0012) |

**Rutas:** `/inicio/explora` (real) · `/inicio/explora/lecciones/:lessonId` (provisional, F1.4) · `/jugar/trivia/:quizId` y `/jugar/resultado/:quizId` (provisionales, F2.4).

**Siguiente:** el motor de lecciones (F1.4, Sprint 3): pasos con barra de progreso, "Saber más" y bloque de preguntas con retroalimentación inmediata.

Estado y pruebas: [docs/TRAZABILIDAD.md](../../../../docs/TRAZABILIDAD.md) §3.
