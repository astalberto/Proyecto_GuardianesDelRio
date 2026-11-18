import '../entities/quiz.dart';

/// Contrato para enviar un quiz terminado (API_CONTRACTS.md §2).
///
/// La implementación real emite `quiz_completed` a través del
/// `ProgressEventRepository` de `core/` (Sprint 4); el cliente nunca envía
/// puntos. Lanza `ValidationFailure` si el envío está mal formado.
abstract interface class QuizRepository {
  Future<QuizResult> submitQuiz(QuizSubmission submission);
}
