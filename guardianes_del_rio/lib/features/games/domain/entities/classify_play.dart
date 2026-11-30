import 'game.dart';

enum ClassifyResult {
  /// La categoría elegida es la de la tarjeta.
  right,

  /// Era otra: la app explica cuál y por qué.
  wrong,

  /// La tarjeta ya estaba respondida o la categoría no existe.
  ignored,
}

/// Partida de un reto de clasificar ("Mitos y datos", "¿Esto se reporta?",
/// ADR-0028). Las tarjetas se ven de a una. Cada una se responde una sola vez
/// y después se pasa a la siguiente. Equivocarse no castiga: el reto se
/// completa al responderlas todas, y lo que cuenta es lo que se aprende.
final class ClassifyPlay {
  ClassifyPlay._({
    required this.config,
    required this.index,
    required List<String?> answers,
  }) : answers = List.unmodifiable(answers);

  factory ClassifyPlay.start(ClassifyConfig config) => ClassifyPlay._(
    config: config,
    index: 0,
    answers: List.filled(config.cards.length, null),
  );

  final ClassifyConfig config;

  /// La tarjeta que se ve ahora.
  final int index;

  /// La categoría que se eligió en cada tarjeta; `null` si todavía no.
  final List<String?> answers;

  ClassifyCard get card => config.cards[index];
  int get total => config.cards.length;

  /// Lo que se respondió en la tarjeta de ahora.
  String? get answer => answers[index];
  bool get answered => answer != null;
  bool get isLast => index == total - 1;

  /// Todas respondidas: el reto se completó.
  bool get isComplete => answers.every((answer) => answer != null);

  bool isRight(int cardIndex) =>
      answers[cardIndex] == config.cards[cardIndex].answer;

  int get rightCount => [
    for (var cardIndex = 0; cardIndex < total; cardIndex++)
      if (isRight(cardIndex)) cardIndex,
  ].length;

  (ClassifyPlay, ClassifyResult) choose(String categoryId) {
    if (answered || config.category(categoryId) == null) {
      return (this, ClassifyResult.ignored);
    }
    final next = ClassifyPlay._(
      config: config,
      index: index,
      answers: [...answers]..[index] = categoryId,
    );
    return (
      next,
      categoryId == card.answer ? ClassifyResult.right : ClassifyResult.wrong,
    );
  }

  /// La siguiente tarjeta, si la de ahora ya se respondió.
  ClassifyPlay next() => answered && !isLast
      ? ClassifyPlay._(config: config, index: index + 1, answers: answers)
      : this;
}
