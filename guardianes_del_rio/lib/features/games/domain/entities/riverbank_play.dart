import 'game.dart';

enum RiverbankResult {
  /// Protege la orilla: el tramo se restaura y vuelve su fauna.
  restored,

  /// Daña la orilla: la app explica por qué y se prueba otra opción.
  wrong,

  /// El tramo ya estaba restaurado o esa opción ya se probó.
  ignored,
}

/// Partida de Ribera viva (ADR-0038). Los tramos se ven de a uno. Una
/// opción que daña la orilla queda descartada y se prueba otra, hasta
/// restaurar el tramo; equivocarse no castiga, pero se cuenta.
final class RiverbankPlay {
  RiverbankPlay._({
    required this.config,
    required this.index,
    required List<List<int>> ruledOut,
    required List<int?> restoredWith,
    required this.lastChoice,
  }) : ruledOut = List.unmodifiable([
         for (final tried in ruledOut) List<int>.unmodifiable(tried),
       ]),
       restoredWith = List.unmodifiable(restoredWith);

  factory RiverbankPlay.start(RiverbankConfig config) => RiverbankPlay._(
    config: config,
    index: 0,
    ruledOut: [for (final _ in config.stretches) const []],
    restoredWith: List.filled(config.stretches.length, null),
    lastChoice: null,
  );

  final RiverbankConfig config;

  /// El tramo que se ve ahora.
  final int index;

  /// Las opciones descartadas en cada tramo.
  final List<List<int>> ruledOut;

  /// La opción que restauró cada tramo; `null` si todavía no.
  final List<int?> restoredWith;

  /// La última opción elegida en el tramo de ahora, para explicarla.
  final int? lastChoice;

  RiverbankStretch get stretch => config.stretches[index];
  int get total => config.stretches.length;
  bool get isLast => index == total - 1;

  /// El tramo de ahora ya está restaurado.
  bool get isRestored => restoredWith[index] != null;
  bool get isComplete => restoredWith.every((choice) => choice != null);
  int get restoredCount =>
      restoredWith.where((choice) => choice != null).length;

  /// Opciones que dañaban la orilla y se eligieron antes de dar con una buena.
  int get extraAttempts =>
      ruledOut.fold(0, (total, tried) => total + tried.length);

  bool isRuledOut(int choiceIndex) => ruledOut[index].contains(choiceIndex);

  RiverbankChoice? get lastChoiceMade => switch (lastChoice) {
    final choice? => stretch.choices[choice],
    null => null,
  };

  (RiverbankPlay, RiverbankResult) choose(int choiceIndex) {
    if (isRestored ||
        choiceIndex < 0 ||
        choiceIndex >= stretch.choices.length ||
        isRuledOut(choiceIndex)) {
      return (this, RiverbankResult.ignored);
    }
    if (stretch.choices[choiceIndex].isGood) {
      return (
        RiverbankPlay._(
          config: config,
          index: index,
          ruledOut: ruledOut,
          restoredWith: [...restoredWith]..[index] = choiceIndex,
          lastChoice: choiceIndex,
        ),
        RiverbankResult.restored,
      );
    }
    return (
      RiverbankPlay._(
        config: config,
        index: index,
        ruledOut: [...ruledOut]..[index] = [...ruledOut[index], choiceIndex],
        restoredWith: restoredWith,
        lastChoice: choiceIndex,
      ),
      RiverbankResult.wrong,
    );
  }

  /// El siguiente tramo, si el de ahora ya está restaurado.
  RiverbankPlay next() => isRestored && !isLast
      ? RiverbankPlay._(
          config: config,
          index: index + 1,
          ruledOut: ruledOut,
          restoredWith: restoredWith,
          lastChoice: null,
        )
      : this;
}
