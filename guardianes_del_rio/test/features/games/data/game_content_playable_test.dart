import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/data/content/content_assets.dart';
import 'package:guardianes_del_rio/features/games/data/repositories/game_repository_impl.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/choice_rounds_play.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/crossword_play.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/game.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/grid_cell.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/match_play.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/maze_play.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/river_cleaner_play.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/word_search_play.dart';

/// Cada juego del contenido empaquetado se puede terminar de verdad: si una
/// palabra no estuviera en la grilla o el laberinto no tuviera salida, un niño
/// se quedaría atascado sin saber por qué.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<GameActivity> offered;

  setUpAll(() async {
    final games = await GameRepositoryImpl(ContentAssets(rootBundle))
        .getGames();
    offered = [for (final game in games) ...game.hubActivities];
  });

  Iterable<T> configs<T extends GameConfig>() =>
      offered.map((activity) => activity.config).whereType<T>();

  test('todas las mecánicas tienen al menos un juego', () {
    expect(configs<WordSearchConfig>(), hasLength(2));
    expect(configs<CrosswordConfig>(), hasLength(1));
    expect(configs<ChoiceRoundsConfig>(), hasLength(3));
    expect(configs<MatchConfig>(), hasLength(1));
    expect(configs<MazeConfig>(), hasLength(1));
    expect(configs<RiverCleanerConfig>(), hasLength(1));
  });

  test('las sopas de letras se resuelven con la pista', () {
    for (final config in configs<WordSearchConfig>()) {
      var play = WordSearchPlay.start(config);
      for (var turn = 0; turn < config.words.length; turn++) {
        final start = play.hint();
        expect(start, isNotNull, reason: 'Falta una palabra en la grilla');
        play = _solveFrom(play, start!);
      }
      expect(play.isComplete, isTrue);
    }
  });

  test('el crucigrama arma una cuadrícula que cabe y se resuelve', () {
    for (final config in configs<CrosswordConfig>()) {
      var play = CrosswordPlay.start(config);
      expect(play.layout.columns, lessThanOrEqualTo(12));
      for (final (index, clue) in config.clues.indexed) {
        play = play.answer(index, clue.answer).$1;
      }
      expect(play.isComplete, isTrue);
    }
  });

  test('las rondas se terminan tocando las correctas', () {
    for (final config in configs<ChoiceRoundsConfig>()) {
      var play = ChoiceRoundsPlay.start(config);
      while (true) {
        for (final (index, option) in play.round.options.indexed) {
          if (option.correct && !play.roundComplete) play = play.tap(index).$1;
        }
        if (play.isLastRound) break;
        play = play.nextRound();
      }
      expect(play.isComplete, isTrue);
    }
  });

  test('las parejas se unen y el laberinto tiene salida', () {
    for (final config in configs<MatchConfig>()) {
      var play = MatchPlay.start(config);
      for (var pair = 0; pair < config.pairs.length; pair++) {
        play = play.tapLeft(pair).$1.tapRight(pair).$1;
      }
      expect(play.isComplete, isTrue);
    }
    for (final config in configs<MazeConfig>()) {
      expect(_canReachGoal(MazePlay.start(config)), isTrue);
    }
  });

  test('el Limpiador se termina sacando basura', () {
    for (final config in configs<RiverCleanerConfig>()) {
      var play = RiverCleanerPlay.start(config);
      var turns = 0;
      while (!play.isComplete && turns++ < 200) {
        final trash = play.slots.indexWhere((item) => item.isTrash);
        play = play.tap(trash < 0 ? 0 : trash).$1;
      }
      expect(play.isComplete, isTrue);
    }
  });
}

WordSearchPlay _solveFrom(WordSearchPlay play, GridCell start) {
  for (final word in play.words) {
    if (play.found.containsKey(word)) continue;
    final length = word.runes.length - 1;
    for (final (rows, columns) in const [
      (0, 1),
      (1, 1),
      (1, 0),
      (1, -1),
      (0, -1),
      (-1, -1),
      (-1, 0),
      (-1, 1),
    ]) {
      final move = play.select(
        start,
        start.offset(rows * length, columns * length),
      );
      if (move.result == WordSearchResult.found) return move.play;
    }
  }
  fail('La pista no lleva a ninguna palabra');
}

/// Búsqueda en anchura con las mismas reglas del juego: limpiar una
/// alcantarilla cuenta como un paso más.
bool _canReachGoal(MazePlay start) {
  final seen = <String>{};
  final queue = [start];
  while (queue.isNotEmpty) {
    final play = queue.removeAt(0);
    if (play.isComplete) return true;
    final key = '${play.position}|${play.cleared}';
    if (!seen.add(key)) continue;
    for (final direction in MazeDirection.values) {
      final (next, result) = play.move(direction);
      if (result != MazeMoveResult.blocked) queue.add(next);
    }
  }
  return false;
}
