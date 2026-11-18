import '../../../../core/error/failure.dart';
import '../entities/quiz.dart';
import '../repositories/lesson_repository.dart';

/// Arma la trivia de una lección: su título y sus preguntas, en orden.
/// Lanza `NotFoundFailure` si la lección no existe o no tiene preguntas.
final class GetQuizUseCase {
  const GetQuizUseCase(this._lessons);

  final LessonRepository _lessons;

  Future<Quiz> call(String lessonId) async {
    final lesson = await _lessons.getLesson(lessonId);
    final questions = await _lessons.getQuestions(lessonId);
    if (questions.isEmpty) {
      throw NotFoundFailure('La lección "$lessonId" no tiene preguntas');
    }
    return Quiz(lessonId: lesson.id, title: lesson.title, questions: questions);
  }
}
