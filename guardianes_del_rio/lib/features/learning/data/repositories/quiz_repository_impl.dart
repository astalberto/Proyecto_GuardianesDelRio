import '../../../../core/domain/events/event_result.dart';
import '../../../../core/domain/events/progress_event.dart';
import '../../../../core/domain/repositories/progress_event_repository.dart';
import '../../../../core/domain/repositories/session_repository.dart';
import '../../../../core/error/failure.dart';
import '../../domain/entities/quiz.dart';
import '../../domain/repositories/quiz_repository.dart';

/// Envía la trivia como `quiz_completed` por el único escritor de eventos
/// (`ProgressEventRepository`, en `core/`). Con el backend simulado del MVP
/// (ADR-0015) y con `POST /events` funciona igual: solo cambia `core/`.
final class QuizRepositoryImpl implements QuizRepository {
  QuizRepositoryImpl(this._events, this._session, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final ProgressEventRepository _events;
  final SessionRepository _session;
  final DateTime Function() _clock;

  @override
  Future<QuizResult> submitQuiz(QuizSubmission submission) async {
    if (submission.answers.isEmpty) {
      throw const ValidationFailure('El quiz no tiene respuestas');
    }
    final result = await _events.submit(
      ProgressEvent.create(
        uid: _session.currentUser.uid,
        type: ProgressEventType.quizCompleted,
        refId: submission.lessonId,
        payload: {
          'answers': [
            for (final answer in submission.answers)
              {
                'questionId': answer.questionId,
                'selectedIndex': answer.selectedIndex,
              },
          ],
        },
        clientCreatedAt: _clock(),
      ),
    );
    return QuizResult(
      status: switch (result.status) {
        EventStatus.processed => QuizSubmissionStatus.processed,
        EventStatus.duplicate => QuizSubmissionStatus.duplicate,
        EventStatus.pending => QuizSubmissionStatus.pending,
        // La trivia pide cuenta (ADR-0026): un invitado no llega aquí. Si
        // llegara, no suma, como un repetido.
        EventStatus.notCounted => QuizSubmissionStatus.duplicate,
      },
      pointsAwarded: result.pointsAwarded,
      totalPoints: result.totalPoints,
      newBadgeIds: result.newBadgeIds,
      completedMissionIds: result.completedMissionIds,
    );
  }
}
