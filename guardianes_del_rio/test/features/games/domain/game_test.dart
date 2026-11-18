import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/entities/zone.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/game.dart';

import '../../../helpers/fake_game_repository.dart';

void main() {
  test('un documento de juego reúne varias actividades', () {
    final game = sampleGames().first;

    expect(game.id, 'A5');
    expect(game.zone, Zone.south);
    expect(game.activities, hasLength(3));
    expect(() => game.activities.clear(), throwsUnsupportedError);
  });

  test('la Zona de juegos muestra primero lo que se puede jugar', () {
    expect(sampleGames().first.hubActivities.map((a) => a.id), [
      'A5-quiz',
      'A5-wordsearch',
    ]);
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

  test('solo las trivias se pueden jugar por ahora', () {
    final playable = {
      for (final game in sampleGames())
        for (final activity in game.activities)
          if (activity.isPlayable) activity.id,
    };

    expect(playable, {'A5-quiz', 'C7-true-false'});
  });

  test('el tipo sale del valor del contenido', () {
    expect(GameActivityType.fromId('word_search'), GameActivityType.wordSearch);
    expect(GameActivityType.values, hasLength(13));
    expect(() => GameActivityType.fromId('ajedrez'), throwsArgumentError);
  });
}
