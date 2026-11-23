import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/choice_rounds_play.dart';
import '../../domain/entities/crossword_play.dart';
import '../../domain/entities/game.dart';
import '../../domain/entities/grid_cell.dart';
import '../../domain/entities/match_play.dart';
import '../../domain/entities/maze_play.dart';
import '../../domain/entities/river_cleaner_play.dart';
import '../../domain/entities/word_search_play.dart';

// Un ViewModel por mecánica. Cada uno guarda la partida (las clases `…Play`
// del dominio, donde vive la lógica) y devuelve el resultado de cada jugada
// para que la pantalla lo cuente. El argumento es la configuración de la
// actividad: la misma instancia mientras el contenido no se recargue.

class WordSearchViewModel extends Notifier<WordSearchPlay> {
  WordSearchViewModel(this.config);

  final WordSearchConfig config;

  @override
  WordSearchPlay build() => WordSearchPlay.start(config);

  WordSearchMove select(GridCell start, GridCell end) {
    final move = state.select(start, end);
    state = move.play;
    return move;
  }
}

final wordSearchViewModelProvider = NotifierProvider.autoDispose
    .family<WordSearchViewModel, WordSearchPlay, WordSearchConfig>(
      WordSearchViewModel.new,
    );

class CrosswordViewModel extends Notifier<CrosswordPlay> {
  CrosswordViewModel(this.config);

  final CrosswordConfig config;

  @override
  CrosswordPlay build() => CrosswordPlay.start(config);

  CrosswordAnswerResult answer(int entryIndex, String text) {
    final (play, result) = state.answer(entryIndex, text);
    state = play;
    return result;
  }
}

final crosswordViewModelProvider = NotifierProvider.autoDispose
    .family<CrosswordViewModel, CrosswordPlay, CrosswordConfig>(
      CrosswordViewModel.new,
    );

class ChoiceRoundsViewModel extends Notifier<ChoiceRoundsPlay> {
  ChoiceRoundsViewModel(this.config);

  final ChoiceRoundsConfig config;

  @override
  ChoiceRoundsPlay build() => ChoiceRoundsPlay.start(config);

  ChoiceTapResult tap(int optionIndex) {
    final (play, result) = state.tap(optionIndex);
    state = play;
    return result;
  }

  void nextRound() => state = state.nextRound();
}

final choiceRoundsViewModelProvider = NotifierProvider.autoDispose
    .family<ChoiceRoundsViewModel, ChoiceRoundsPlay, ChoiceRoundsConfig>(
      ChoiceRoundsViewModel.new,
    );

class MatchViewModel extends Notifier<MatchPlay> {
  MatchViewModel(this.config);

  final MatchConfig config;

  @override
  MatchPlay build() => MatchPlay.start(config);

  MatchResult tapLeft(int pairIndex) {
    final (play, result) = state.tapLeft(pairIndex);
    state = play;
    return result;
  }

  MatchResult tapRight(int pairIndex) {
    final (play, result) = state.tapRight(pairIndex);
    state = play;
    return result;
  }
}

final matchViewModelProvider = NotifierProvider.autoDispose
    .family<MatchViewModel, MatchPlay, MatchConfig>(MatchViewModel.new);

class MazeViewModel extends Notifier<MazePlay> {
  MazeViewModel(this.config);

  final MazeConfig config;

  @override
  MazePlay build() => MazePlay.start(config);

  MazeMoveResult move(MazeDirection direction) {
    final (play, result) = state.move(direction);
    state = play;
    return result;
  }

  MazeMoveResult moveTo(GridCell cell) {
    final (play, result) = state.moveTo(cell);
    state = play;
    return result;
  }
}

final mazeViewModelProvider = NotifierProvider.autoDispose
    .family<MazeViewModel, MazePlay, MazeConfig>(MazeViewModel.new);

class RiverCleanerViewModel extends Notifier<RiverCleanerPlay> {
  RiverCleanerViewModel(this.config);

  final RiverCleanerConfig config;

  @override
  RiverCleanerPlay build() => RiverCleanerPlay.start(config);

  CleanerTapResult tap(int slot) {
    final (play, result) = state.tap(slot);
    state = play;
    return result;
  }
}

final riverCleanerViewModelProvider = NotifierProvider.autoDispose
    .family<RiverCleanerViewModel, RiverCleanerPlay, RiverCleanerConfig>(
      RiverCleanerViewModel.new,
    );

/// Vuelve a empezar la mecánica de [config] (botón "Jugar otra vez").
void restartGamePlay(WidgetRef ref, GameConfig config) => switch (config) {
  WordSearchConfig() => ref.invalidate(wordSearchViewModelProvider(config)),
  CrosswordConfig() => ref.invalidate(crosswordViewModelProvider(config)),
  ChoiceRoundsConfig() => ref.invalidate(choiceRoundsViewModelProvider(config)),
  MatchConfig() => ref.invalidate(matchViewModelProvider(config)),
  MazeConfig() => ref.invalidate(mazeViewModelProvider(config)),
  RiverCleanerConfig() => ref.invalidate(riverCleanerViewModelProvider(config)),
  TriviaConfig() => null,
};
