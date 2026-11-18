import 'lesson.dart';

enum QuestionType { multipleChoice, trueFalse }

/// Pregunta reutilizable en lecciones, trivias y misiones
/// (DATA_MODEL.md, Question).
///
/// [correctIndex] llega al cliente solo para dar retroalimentación inmediata:
/// el puntaje lo recalcula el backend con las respuestas enviadas
/// (SECURITY.md §5).
final class Question {
  Question({
    required this.id,
    required this.text,
    required this.type,
    required List<String> options,
    required this.correctIndex,
    required this.feedbackCorrect,
    required this.feedbackWrong,
    required this.difficulty,
    List<String> tags = const [],
  }) : options = List.unmodifiable(options),
       tags = List.unmodifiable(tags),
       assert(options.length >= 2 && options.length <= 4, 'De 2 a 4 opciones'),
       assert(
         type != QuestionType.trueFalse || options.length == 2,
         'Verdadero o falso lleva exactamente 2 opciones',
       ),
       assert(
         correctIndex >= 0 && correctIndex < options.length,
         'correctIndex fuera de rango',
       );

  final String id;
  final String text;
  final QuestionType type;
  final List<String> options;
  final int correctIndex;

  /// Mensaje al acertar.
  final String feedbackCorrect;

  /// Mensaje al fallar: amable, nunca regaña ("¡Casi! …").
  final String feedbackWrong;
  final Difficulty difficulty;

  /// Río o sector al que se refiere (para armar trivias).
  final List<String> tags;

  bool isCorrect(int selectedIndex) => selectedIndex == correctIndex;
}
