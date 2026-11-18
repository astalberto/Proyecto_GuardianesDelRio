import '../entities/lesson.dart';
import '../entities/question.dart';
import '../repositories/lesson_repository.dart';

/// Una lección con las preguntas de sus bloques, listas para recorrerla.
final class LessonContent {
  LessonContent({required this.lesson, required List<Question> questions})
    : questions = {for (final question in questions) question.id: question};

  final Lesson lesson;

  /// Preguntas por ID, para resolver los `questionIds` de cada bloque.
  final Map<String, Question> questions;

  bool get hasQuestions => questions.isNotEmpty;
}

/// Lanza `NotFoundFailure` si la lección no existe o no está publicada.
final class GetLessonUseCase {
  const GetLessonUseCase(this._lessons);

  final LessonRepository _lessons;

  Future<LessonContent> call(String lessonId) async => LessonContent(
    lesson: await _lessons.getLesson(lessonId),
    questions: await _lessons.getQuestions(lessonId),
  );
}
