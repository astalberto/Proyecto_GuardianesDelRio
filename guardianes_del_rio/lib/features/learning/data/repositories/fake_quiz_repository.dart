import '../../../../core/error/failure.dart';
import '../../domain/entities/quiz.dart';
import '../../domain/repositories/quiz_repository.dart';

/// Imita la respuesta del backend a `quiz_completed`: el primer envío del día
/// de una lección puntúa y los siguientes llegan como `duplicate`, igual que
/// con el ID determinista real (`{uid}_{lessonId}_quiz_completed_{yyyymmdd}`).
final class FakeQuizRepository implements QuizRepository {
  FakeQuizRepository({
    this.latency = const Duration(milliseconds: 300),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  /// Valor provisional: los puntos reales los fija el backend (decisión D6).
  static const provisionalPoints = 20;

  final Duration latency;
  final DateTime Function() _clock;
  final Set<String> _submittedKeys = {};

  @override
  Future<QuizResult> submitQuiz(QuizSubmission submission) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    if (submission.answers.isEmpty) {
      throw const ValidationFailure('El quiz no tiene respuestas');
    }
    final now = _clock();
    final key = '${submission.lessonId}_${now.year}-${now.month}-${now.day}';
    if (!_submittedKeys.add(key)) {
      return QuizResult(
        status: QuizSubmissionStatus.duplicate,
        pointsAwarded: 0,
      );
    }
    return QuizResult(
      status: QuizSubmissionStatus.processed,
      pointsAwarded: provisionalPoints,
    );
  }
}
