import 'game.dart';

enum ChoiceTapResult {
  /// Era una de las que había que encontrar.
  found,

  /// No era: se explica sin regañar y se puede seguir.
  notThisOne,

  /// Se coloreó (modo color).
  colored,

  /// Se eligió (modo elegir: todas valen).
  chosen,

  /// Ya estaba tocada o la ronda ya terminó.
  ignored,
}

/// Partida de rondas de elegir (detective, errores, reto visual). No hay
/// vidas ni tiempo: equivocarse solo marca la opción como "no era".
final class ChoiceRoundsPlay {
  ChoiceRoundsPlay._({
    required this.config,
    required this.roundIndex,
    required Set<int> selected,
    required Set<int> dismissed,
  }) : selected = Set.unmodifiable(selected),
       dismissed = Set.unmodifiable(dismissed);

  factory ChoiceRoundsPlay.start(ChoiceRoundsConfig config) =>
      ChoiceRoundsPlay._(
        config: config,
        roundIndex: 0,
        selected: const {},
        dismissed: const {},
      );

  final ChoiceRoundsConfig config;
  final int roundIndex;

  /// Opciones de la ronda actual ya encontradas, coloreadas o elegidas.
  final Set<int> selected;

  /// Opciones de la ronda actual tocadas que no eran.
  final Set<int> dismissed;

  ChoiceRound get round => config.rounds[roundIndex];
  int get roundCount => config.rounds.length;
  bool get isLastRound => roundIndex == roundCount - 1;
  bool get roundComplete => selected.length >= round.target;
  bool get isComplete => isLastRound && roundComplete;

  (ChoiceRoundsPlay, ChoiceTapResult) tap(int optionIndex) {
    if (roundComplete ||
        selected.contains(optionIndex) ||
        dismissed.contains(optionIndex)) {
      return (this, ChoiceTapResult.ignored);
    }
    final option = round.options[optionIndex];
    if (round.mode == ChoiceMode.find && !option.correct) {
      return (
        _copy(dismissed: {...dismissed, optionIndex}),
        ChoiceTapResult.notThisOne,
      );
    }
    return (
      _copy(selected: {...selected, optionIndex}),
      switch (round.mode) {
        ChoiceMode.find => ChoiceTapResult.found,
        ChoiceMode.color => ChoiceTapResult.colored,
        ChoiceMode.choose => ChoiceTapResult.chosen,
      },
    );
  }

  /// Pasa a la siguiente ronda; no hace nada si la actual no terminó o era
  /// la última.
  ChoiceRoundsPlay nextRound() {
    if (!roundComplete || isLastRound) return this;
    return ChoiceRoundsPlay._(
      config: config,
      roundIndex: roundIndex + 1,
      selected: const {},
      dismissed: const {},
    );
  }

  ChoiceRoundsPlay _copy({Set<int>? selected, Set<int>? dismissed}) =>
      ChoiceRoundsPlay._(
        config: config,
        roundIndex: roundIndex,
        selected: selected ?? this.selected,
        dismissed: dismissed ?? this.dismissed,
      );
}
