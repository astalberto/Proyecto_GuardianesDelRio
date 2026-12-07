import 'game.dart';

/// Cómo se juega Antes de que llegue al río (ADR-0038).
enum DrainMode {
  /// Cada objeto tarda `timePerCard` en llegar al río.
  timed,

  /// Sin tiempo: el objeto espera hasta que se decida.
  relaxed,
}

/// Qué pasó con un objeto.
enum DrainOutcome {
  /// Se separó donde va.
  right,

  /// Se separó en otro lugar: la app explica dónde iba y por qué.
  wrong,

  /// No se decidió a tiempo y llegó al río.
  reachedRiver,
}

/// Partida de Antes de que llegue al río. Los objetos se ven de a uno; cada
/// uno se decide una sola vez y después se pasa al siguiente. Lo que termina
/// en el lugar equivocado o en el río ensucia el agua ([riverHealth]), pero
/// no castiga: el reto se completa al pasar por todos.
final class DrainPlay {
  DrainPlay._({
    required this.config,
    required this.mode,
    required this.index,
    required List<String?> answers,
    required List<DrainOutcome?> outcomes,
    required this.remaining,
  }) : answers = List.unmodifiable(answers),
       outcomes = List.unmodifiable(outcomes);

  /// Sin `timePerCard` en el contenido no hay tiempo.
  factory DrainPlay.start(
    DrainConfig config, {
    DrainMode mode = DrainMode.relaxed,
  }) {
    final time = config.timePerCard;
    return DrainPlay._(
      config: config,
      mode: time == null ? DrainMode.relaxed : mode,
      index: 0,
      answers: List.filled(config.cards.length, null),
      outcomes: List.filled(config.cards.length, null),
      remaining: time ?? Duration.zero,
    );
  }

  final DrainConfig config;
  final DrainMode mode;

  /// El objeto que se ve ahora.
  final int index;

  /// Dónde se separó cada objeto; `null` si todavía no o si llegó al río.
  final List<String?> answers;
  final List<DrainOutcome?> outcomes;

  /// Lo que le falta al objeto de ahora para llegar al río.
  final Duration remaining;

  bool get isTimed => mode == DrainMode.timed;
  ClassifyCard get card => config.cards[index];
  int get total => config.cards.length;
  DrainOutcome? get outcome => outcomes[index];
  String? get answer => answers[index];
  bool get answered => outcome != null;
  bool get isLast => index == total - 1;
  bool get isComplete => outcomes.every((outcome) => outcome != null);
  int get decided => outcomes.where((outcome) => outcome != null).length;

  int get rightCount =>
      outcomes.where((outcome) => outcome == DrainOutcome.right).length;

  /// Objetos que terminaron en el lugar equivocado o en el río.
  int get pollutedCount => outcomes
      .where(
        (outcome) =>
            outcome == DrainOutcome.wrong ||
            outcome == DrainOutcome.reachedRiver,
      )
      .length;

  /// De 1 (agua limpia) a 0: baja con cada objeto mal separado.
  double get riverHealth => 1 - pollutedCount / total;

  /// Separa el objeto de ahora en [categoryId]. `null` si ya estaba decidido
  /// o la categoría no existe.
  (DrainPlay, DrainOutcome?) choose(String categoryId) {
    if (answered || config.category(categoryId) == null) return (this, null);
    final outcome = categoryId == card.answer
        ? DrainOutcome.right
        : DrainOutcome.wrong;
    return (_decide(categoryId, outcome), outcome);
  }

  /// Avanza el reloj del objeto de ahora; al acabarse, llega al río.
  DrainPlay tick(Duration elapsed) {
    if (!isTimed || answered) return this;
    final left = remaining - elapsed;
    if (left > Duration.zero) return _copy(remaining: left);
    return _decide(null, DrainOutcome.reachedRiver);
  }

  /// El siguiente objeto, si el de ahora ya se decidió.
  DrainPlay next() => answered && !isLast
      ? _copy(index: index + 1, remaining: config.timePerCard ?? Duration.zero)
      : this;

  DrainPlay _decide(String? categoryId, DrainOutcome outcome) => DrainPlay._(
    config: config,
    mode: mode,
    index: index,
    answers: [...answers]..[index] = categoryId,
    outcomes: [...outcomes]..[index] = outcome,
    remaining: outcome == DrainOutcome.reachedRiver ? Duration.zero : remaining,
  );

  DrainPlay _copy({int? index, Duration? remaining}) => DrainPlay._(
    config: config,
    mode: mode,
    index: index ?? this.index,
    answers: answers,
    outcomes: outcomes,
    remaining: remaining ?? this.remaining,
  );
}
