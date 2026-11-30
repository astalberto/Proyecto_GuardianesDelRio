import 'game.dart';

/// Qué tan cerca quedó una estimación, según la distancia a la respuesta
/// sobre el rango de la pregunta: 76 en vez de 76,6 de 0 a 150 es "¡Justo!".
enum Closeness {
  exact('¡Justo!'),
  veryClose('Muy cerca'),
  close('Cerca'),
  far('Lejos');

  const Closeness(this.label);

  final String label;

  /// Justo o muy cerca: cuenta como un buen cálculo.
  bool get isGood => this == exact || this == veryClose;

  static Closeness of(EstimateQuestion question, double guess) {
    final error =
        (guess - question.answer).abs() / (question.max - question.min);
    if (error <= 0.03) return exact;
    if (error <= 0.10) return veryClose;
    if (error <= 0.25) return close;
    return far;
  }
}

/// Partida de "¿Cuánto crees?" (ADR-0028): una pregunta a la vez. Al
/// comprobar se ve el dato del periódico y qué tan cerca se quedó; no hay
/// respuesta incorrecta que castigue, el reto se completa al comprobarlas
/// todas.
final class EstimatePlay {
  EstimatePlay._({
    required this.config,
    required this.index,
    required List<double?> guesses,
  }) : guesses = List.unmodifiable(guesses);

  factory EstimatePlay.start(EstimateConfig config) => EstimatePlay._(
    config: config,
    index: 0,
    guesses: List.filled(config.questions.length, null),
  );

  final EstimateConfig config;
  final int index;

  /// Lo que se estimó en cada pregunta; `null` si todavía no se comprobó.
  final List<double?> guesses;

  EstimateQuestion get question => config.questions[index];
  int get total => config.questions.length;
  double? get guess => guesses[index];
  bool get checked => guess != null;
  bool get isLast => index == total - 1;
  bool get isComplete => guesses.every((guess) => guess != null);

  /// Qué tan cerca quedó la pregunta [questionIndex]; `null` sin comprobar.
  Closeness? closenessAt(int questionIndex) {
    final guess = guesses[questionIndex];
    return guess == null
        ? null
        : Closeness.of(config.questions[questionIndex], guess);
  }

  /// Cuántas quedaron justas o muy cerca.
  int get goodCount => [
    for (var questionIndex = 0; questionIndex < total; questionIndex++)
      if (closenessAt(questionIndex)?.isGood ?? false) questionIndex,
  ].length;

  /// Comprueba [value], ajustado al rango y al paso del deslizador. Una
  /// pregunta ya comprobada no cambia.
  (EstimatePlay, Closeness) check(double value) {
    if (checked) return (this, closenessAt(index)!);
    final guess = snap(question, value);
    final next = EstimatePlay._(
      config: config,
      index: index,
      guesses: [...guesses]..[index] = guess,
    );
    return (next, Closeness.of(question, guess));
  }

  /// La siguiente pregunta, si la de ahora ya se comprobó.
  EstimatePlay next() => checked && !isLast
      ? EstimatePlay._(config: config, index: index + 1, guesses: guesses)
      : this;

  /// Dónde empieza el deslizador: a la mitad del rango, en un paso exacto.
  static double startValue(EstimateQuestion question) =>
      snap(question, (question.min + question.max) / 2);

  /// [value] dentro del rango y sobre un paso del deslizador.
  static double snap(EstimateQuestion question, double value) {
    final steps = ((value - question.min) / question.step).round();
    final snapped = question.min + steps * question.step;
    return snapped.clamp(question.min, question.max).toDouble();
  }
}
