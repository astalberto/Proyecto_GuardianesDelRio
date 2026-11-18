import '../../../../core/domain/events/event_result.dart';
import '../../../../core/domain/events/progress_event.dart';
import '../../../../core/domain/repositories/progress_event_repository.dart';
import '../../../../core/domain/repositories/session_repository.dart';
import '../entities/question.dart';
import '../entities/quiz.dart';
import '../repositories/quiz_repository.dart';

// Los tres hechos que emite learning (API_CONTRACTS.md §3.2). El cliente solo
// cuenta qué pasó: los puntos, misiones e insignias los decide el backend.

/// Registra una respuesta (`question_answered`). Contar la misma pregunta dos
/// veces el mismo día es seguro: el ID diario la deja como `duplicate`.
final class AnswerQuestionUseCase {
  AnswerQuestionUseCase(
    this._events,
    this._session, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final ProgressEventRepository _events;
  final SessionRepository _session;
  final DateTime Function() _clock;

  Future<EventResult> call(Question question, int selectedIndex) =>
      _events.submit(
        ProgressEvent.create(
          uid: _session.currentUser.uid,
          type: ProgressEventType.questionAnswered,
          refId: question.id,
          payload: {'selectedIndex': selectedIndex},
          clientCreatedAt: _clock(),
        ),
      );
}

/// Envía las respuestas crudas de una trivia terminada (`quiz_completed`).
final class SubmitQuizUseCase {
  const SubmitQuizUseCase(this._quizzes);

  final QuizRepository _quizzes;

  Future<QuizResult> call(String lessonId, Map<String, int> answers) =>
      _quizzes.submitQuiz(
        QuizSubmission(
          lessonId: lessonId,
          answers: [
            for (final MapEntry(key: questionId, value: selected)
                in answers.entries)
              QuizAnswer(questionId: questionId, selectedIndex: selected),
          ],
        ),
      );
}

/// Marca una lección como terminada (`lesson_completed`, una vez en la vida).
final class CompleteLessonUseCase {
  CompleteLessonUseCase(
    this._events,
    this._session, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final ProgressEventRepository _events;
  final SessionRepository _session;
  final DateTime Function() _clock;

  Future<EventResult> call(String lessonId) => _events.submit(
    ProgressEvent.create(
      uid: _session.currentUser.uid,
      type: ProgressEventType.lessonCompleted,
      refId: lessonId,
      clientCreatedAt: _clock(),
    ),
  );
}
