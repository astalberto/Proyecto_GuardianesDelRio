import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/entities/zone.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/game.dart';

import '../../../helpers/fake_game_repository.dart';

void main() {
  test('un documento de juego reúne varias actividades', () {
    final game = sampleGames().first;

    expect(game.id, 'A5');
    expect(game.zone, Zone.south);
    expect(game.activities, hasLength(5));
    expect(() => game.activities.clear(), throwsUnsupportedError);
  });

  test('la Zona de juegos muestra primero lo que se puede jugar', () {
    final north = sampleGames()[2];

    expect(north.hubActivities.map((a) => a.id), [
      'C7-true-false',
      'C7-crossword',
      'C7-match',
      'C7-visual',
    ]);
    expect(north.hubActivities.last.isPlayable, isFalse);
  });

  test('las piezas de lectura y los temas sensibles no se ofrecen', () {
    final centro = sampleGames()[1];

    expect(centro.activities, hasLength(2));
    expect(centro.hubActivities, isEmpty);
  });

  test('un juego sensible tampoco se ofrece', () {
    const activity = GameActivity(
      id: 'X-quiz',
      type: GameActivityType.quiz,
      title: 'Trivia',
      sensitive: true,
      config: TriviaConfig(lessonId: 'l1'),
    );

    expect(activity.isPlayable, isTrue);
    expect(activity.showsInHub, isFalse);
  });

  test('se juega todo lo que trae su adaptación; sin ella, no', () {
    final playable = {
      for (final game in sampleGames())
        for (final activity in game.activities)
          if (activity.isPlayable) activity.id,
    };

    expect(playable, {
      'A5-wordsearch',
      'A5-quiz',
      'A5-detective',
      'A5-maze',
      'C7-true-false',
      'C7-crossword',
      'C7-match',
      'GDR-limpiador',
    });
  });

  test('los juegos propios de la app van destacados y sin zona', () {
    final own = sampleGames().last;

    expect(own.zone, isNull);
    expect(own.featured, isTrue);
    expect(
      () => Game(id: 'X', title: 'X', activities: const []),
      throwsA(isA<AssertionError>()),
    );
  });

  test('una actividad sabe a qué juego pertenece', () {
    expect(Game.idOfActivity('A5-wordsearch'), 'A5');
    expect(Game.idOfActivity('C7-true-false'), 'C7');
    expect(
      sampleGames().first.activity('A5-maze')?.title,
      'Laberinto del agua',
    );
    expect(sampleGames().first.activity('A5-nada'), isNull);
  });

  test('el tipo y la dificultad salen del valor del contenido', () {
    expect(GameActivityType.fromId('word_search'), GameActivityType.wordSearch);
    expect(
      GameActivityType.fromId('river_cleaner'),
      GameActivityType.riverCleaner,
    );
    expect(GameActivityType.values, hasLength(14));
    expect(() => GameActivityType.fromId('ajedrez'), throwsArgumentError);
    expect(GameDifficulty.fromId('medium'), GameDifficulty.medium);
    expect(GameDifficulty.fromId('extrema'), isNull);
  });

  test('cada ronda sabe cuántas opciones hay que tocar', () {
    final rounds = sampleDetective().rounds;

    expect(rounds.first.target, 2, reason: 'find: las correctas');
    expect(rounds.last.target, 1, reason: 'choose: una');
  });
}
