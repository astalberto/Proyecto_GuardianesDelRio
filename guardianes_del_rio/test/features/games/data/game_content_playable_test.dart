import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/data/content/content_assets.dart';
import 'package:guardianes_del_rio/features/games/data/repositories/game_repository_impl.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/classify_play.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/crossword_play.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/estimate_play.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/game.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/grid_cell.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/river_cleaner_play.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/word_search_play.dart';

/// Cada reto del contenido empaquetado se puede terminar de verdad: si una
/// palabra no estuviera en la grilla o una tarjeta no tuviera su categoría,
/// alguien se quedaría atascado sin saber por qué (ADR-0024 y ADR-0028).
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

  test('los Retos ofrecen las 9 actividades de ADR-0028', () {
    expect(offered.map((activity) => activity.id), [
      'A5-wordsearch',
      'A5-quiz',
      'C7-true-false',
      'C7-crossword',
      'C7-wordsearch',
      'GDR-reportar',
      'GDR-estimar',
      'GDR-mitos',
      'GDR-limpiador',
    ]);
    expect(configs<WordSearchConfig>(), hasLength(2));
    expect(configs<CrosswordConfig>(), hasLength(1));
    expect(configs<TriviaConfig>(), hasLength(2));
    expect(configs<ClassifyConfig>(), hasLength(2));
    expect(configs<EstimateConfig>(), hasLength(1));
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

  test('cada tarjeta se acierta con su categoría y dice su fuente', () {
    for (final config in configs<ClassifyConfig>()) {
      var play = ClassifyPlay.start(config);
      for (final card in config.cards) {
        expect(card.sourceLabel, isNotNull, reason: card.text);
        expect(play.choose(card.answer).$2, ClassifyResult.right);
        play = play.choose(card.answer).$1.next();
      }
      expect(play.isComplete, isTrue);
      expect(play.rightCount, config.cards.length);
    }
  });

  test('cada estimación se puede dar justa con el deslizador', () {
    for (final config in configs<EstimateConfig>()) {
      var play = EstimatePlay.start(config);
      for (final question in config.questions) {
        expect(question.sourceLabel, isNotNull, reason: question.prompt);
        final (checked, closeness) = play.check(question.answer);
        expect(closeness, Closeness.exact, reason: question.prompt);
        play = checked.next();
      }
      expect(play.isComplete, isTrue);
    }
  });

  test('el Limpiador se completa sin tiempo y en el contrarreloj', () {
    for (final config in configs<RiverCleanerConfig>()) {
      expect(config.timeLimit, const Duration(seconds: 60));
      for (final mode in CleanerMode.values) {
        var play = RiverCleanerPlay.start(config, mode: mode);
        var turns = 0;
        while (!play.reachedGoal && turns++ < 200) {
          final trash = play.slots.indexWhere((item) => item.isTrash);
          play = play.tap(trash < 0 ? 0 : trash).$1;
        }
        play = play.tick(config.timeLimit!);
        expect(play.isComplete, isTrue, reason: mode.name);
      }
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
