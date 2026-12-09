import 'question.dart';

/// Trivia: las preguntas de una lección, jugadas una tras otra. Su ID es el de
/// la lección, que es también el `refId` de `quiz_completed`.
final class Quiz {
  Quiz({
    required this.lessonId,
    required this.title,
    required List<Question> questions,
  }) : questions = List.unmodifiable(questions),
       assert(questions.isNotEmpty, 'Una trivia tiene al menos 1 pregunta');

  final String lessonId;
  final String title;
  final List<Question> questions;
}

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

  /// El servidor rechazó el envío (422): no suma, y reintentar enviaría lo
  /// mismo.
  rejected,
}

/// Respuesta del backend al quiz (API_CONTRACTS.md §3.4).
final class QuizResult {
  QuizResult({
    required this.status,
    required this.pointsAwarded,
    required this.totalPoints,
    List<String> newBadgeIds = const [],
    List<String> completedMissionIds = const [],
  }) : newBadgeIds = List.unmodifiable(newBadgeIds),
       completedMissionIds = List.unmodifiable(completedMissionIds);

  final QuizSubmissionStatus status;

  /// Gotas XP otorgadas por el servidor; 0 si es `duplicate` o `pending`.
  final int pointsAwarded;

  /// Saldo del jugador después de este envío.
  final int totalPoints;
  final List<String> newBadgeIds;
  final List<String> completedMissionIds;
}
