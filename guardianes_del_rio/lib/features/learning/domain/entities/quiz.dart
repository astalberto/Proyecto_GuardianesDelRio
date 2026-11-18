/// Respuesta cruda a una pregunta: el cliente nunca dice si acertó.
final class QuizAnswer {
  const QuizAnswer({required this.questionId, required this.selectedIndex});

  final String questionId;
  final int selectedIndex;
}

/// Lo que la app envía al terminar un quiz (payload de `quiz_completed`,
/// API_CONTRACTS.md §3.3). No lleva puntaje: lo calcula el servidor.
final class QuizSubmission {
  QuizSubmission({required this.lessonId, required List<QuizAnswer> answers})
    : answers = List.unmodifiable(answers);

  final String lessonId;
  final List<QuizAnswer> answers;
}

enum QuizSubmissionStatus {
  /// El backend procesó el evento y otorgó puntos.
  processed,

  /// Ya se había enviado hoy: no vuelve a puntuar (idempotencia).
  duplicate,

  /// Sin conexión: el evento quedó en la cola y se enviará después.
  pending,
}

/// Respuesta del backend al quiz (API_CONTRACTS.md §3.4).
final class QuizResult {
  QuizResult({
    required this.status,
    required this.pointsAwarded,
    List<String> newBadgeIds = const [],
  }) : newBadgeIds = List.unmodifiable(newBadgeIds);

  final QuizSubmissionStatus status;

  /// Gotas XP otorgadas por el servidor; 0 si es `duplicate` o `pending`.
  final int pointsAwarded;
  final List<String> newBadgeIds;
}
