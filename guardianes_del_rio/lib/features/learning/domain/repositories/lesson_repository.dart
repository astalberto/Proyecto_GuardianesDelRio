import '../entities/lesson.dart';
import '../entities/question.dart';

/// Contrato de lecciones (API_CONTRACTS.md §2). Lectura directa de Firestore.
///
/// Todos los métodos lanzan un `Failure` (`core/error/failure.dart`) si algo
/// falla; [getLesson] y [getQuestions] lanzan `NotFoundFailure` si la lección
/// no existe o no está publicada.
abstract interface class LessonRepository {
  /// Lecciones publicadas ordenadas por `order`; si se da [riverId], solo las
  /// de ese río.
  Future<List<LessonSummary>> getLessons({String? riverId});

  Future<Lesson> getLesson(String lessonId);

  /// Preguntas de la lección, en el orden en que aparecen en sus pasos.
  Future<List<Question>> getQuestions(String lessonId);
}
