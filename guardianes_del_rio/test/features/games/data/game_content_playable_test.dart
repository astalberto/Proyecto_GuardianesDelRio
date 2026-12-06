import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/data/content/content_assets.dart';
import 'package:guardianes_del_rio/features/games/data/repositories/game_repository_impl.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/bridge_play.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/classify_play.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/crossword_play.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/drain_play.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/estimate_play.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/game.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/grid_cell.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/river_cleaner_play.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/riverbank_play.dart';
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

  test('los Retos ofrecen las 9 actividades de ADR-0028 y las 3 de '
      'ADR-0038', () {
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
      'GDR-puente',
      'GDR-desague',
      'GDR-ribera',
    ]);
    expect(configs<WordSearchConfig>(), hasLength(2));
    expect(configs<CrosswordConfig>(), hasLength(1));
    expect(configs<TriviaConfig>(), hasLength(2));
    expect(configs<ClassifyConfig>(), hasLength(2));
    expect(configs<EstimateConfig>(), hasLength(1));
    expect(configs<RiverCleanerConfig>(), hasLength(1));
    expect(configs<BridgeConfig>(), hasLength(1));
    expect(configs<DrainConfig>(), hasLength(1));
    expect(configs<RiverbankConfig>(), hasLength(1));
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

  test('el puente se aguanta sacando la basura a tiempo, con y sin reloj', () {
    for (final config in configs<BridgeConfig>()) {
      expect(config.sourceLabel, isNotNull);
      for (final mode in BridgeMode.values) {
        var play = BridgePlay.start(config, mode: mode);
        var steps = 0;
        // Alguien atento: cada paso de la pantalla saca la basura que se ve.
        while (!play.isOver && steps++ < 2000) {
          for (var index = 0; index < play.items.length; index++) {
            final drifting = play.items[index];
            if (drifting.visible && drifting.item.isTrash) {
              play = play.tap(index).$1;
            }
          }
          play = play.tick(const Duration(milliseconds: 200));
        }
        expect(play.isComplete, isTrue, reason: mode.name);
        expect(play.stuck, 0, reason: mode.name);
      }
    }
  });

  test('cada objeto del desagüe se separa bien y dice su fuente', () {
    for (final config in configs<DrainConfig>()) {
      expect(config.timePerCard, const Duration(seconds: 12));
      var play = DrainPlay.start(config, mode: DrainMode.timed);
      for (final card in config.cards) {
        expect(card.sourceLabel, isNotNull, reason: card.text);
        expect(card.iconName, isNotNull, reason: card.text);
        if (card.sourceUrl case final url?) {
          expect(url, startsWith('https://'), reason: card.text);
        }
        final (decided, outcome) = play.choose(card.answer);
        expect(outcome, DrainOutcome.right, reason: card.text);
        play = decided.next();
      }
      expect(play.isComplete, isTrue);
      expect(play.riverHealth, 1);
      expect(
        config.cards.where((card) => card.sourceUrl != null),
        isNotEmpty,
        reason: 'Cita al menos una fuente oficial (ADR-0038)',
      );
    }
  });

  test('cada tramo de la ribera se restaura y cada opción dice su fuente', () {
    for (final config in configs<RiverbankConfig>()) {
      var play = RiverbankPlay.start(config);
      for (final stretch in config.stretches) {
        for (final choice in stretch.choices) {
          expect(choice.sourceLabel, isNotNull, reason: choice.label);
        }
        final good = stretch.choices.indexWhere((choice) => choice.isGood);
        expect(play.choose(good).$2, RiverbankResult.restored);
        play = play.choose(good).$1.next();
      }
      expect(play.isComplete, isTrue);
      expect(play.extraAttempts, 0);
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
