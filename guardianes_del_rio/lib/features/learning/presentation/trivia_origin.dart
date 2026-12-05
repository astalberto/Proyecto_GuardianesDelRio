import '../../../core/navigation/app_routes.dart';

/// Desde dónde se abrió una trivia (ADR-0037). La de una lección se queda en
/// Lecciones (Inicio): al terminar, el resultado vuelve a Lecciones. Una
/// trivia suelta vive en Retos.
enum TriviaOrigin {
  play,
  lesson;

  /// El enlace de regreso de la trivia y del resultado.
  String get backLabel => switch (this) {
    play => 'Retos',
    lesson => 'Lecciones',
  };

  String get backLocation => switch (this) {
    play => AppRoutes.play,
    lesson => AppRoutes.explore,
  };

  String trivia(String lessonId) => switch (this) {
    play => AppRoutes.trivia(lessonId),
    lesson => AppRoutes.lessonTrivia(lessonId),
  };

  String result(String lessonId) => switch (this) {
    play => AppRoutes.triviaResult(lessonId),
    lesson => AppRoutes.lessonTriviaResult(lessonId),
  };
}
