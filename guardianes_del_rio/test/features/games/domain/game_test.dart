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

  test('los Retos ofrecen solo lo que se puede jugar', () {
    final north = sampleGames()[2];

    expect(north.activities, hasLength(3));
    expect(north.hubActivities.map((a) => a.id), [
      'C7-true-false',
      'C7-crossword',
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

  test('un juego que el admin deshabilitó no se ofrece (ADR-0029)', () {
    const activity = GameActivity(
      id: 'X-quiz',
      type: GameActivityType.quiz,
      title: 'Trivia',
      enabled: false,
      config: TriviaConfig(lessonId: 'l1'),
    );

    expect(activity.isPlayable, isTrue);
    expect(activity.showsInHub, isFalse);
  });

  test('se juega todo lo que trae sus datos; sin ellos, no', () {
    final playable = {
      for (final game in sampleGames())
        for (final activity in game.activities)
          if (activity.isPlayable) activity.id,
    };

    expect(playable, {
      'A5-wordsearch',
      'A5-quiz',
      'C7-true-false',
      'C7-crossword',
      'GDR-reportar',
      'GDR-estimar',
      'GDR-mitos',
      'GDR-limpiador',
    });
  });

  test('los retos propios de la app van destacados y sin zona', () {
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
    expect(Game.idOfActivity('GDR-mitos'), 'GDR');
    expect(
      sampleGames().first.activity('A5-quiz')?.title,
      'Trivia del río Malacatos',
    );
    expect(sampleGames().first.activity('A5-nada'), isNull);
  });

  test('el tipo y la dificultad salen del valor del contenido', () {
    expect(GameActivityType.fromId('word_search'), GameActivityType.wordSearch);
    expect(
      GameActivityType.fromId('myth_or_fact'),
      GameActivityType.mythOrFact,
    );
    expect(
      GameActivityType.fromId('report_check'),
      GameActivityType.reportCheck,
    );
    expect(
      GameActivityType.fromId('bridge_unclog'),
      GameActivityType.bridgeUnclog,
    );
    expect(
      GameActivityType.fromId('hazard_drain'),
      GameActivityType.hazardDrain,
    );
    expect(GameActivityType.fromId('riverbank'), GameActivityType.riverbank);
    expect(GameActivityType.values, hasLength(15));
    expect(() => GameActivityType.fromId('ajedrez'), throwsArgumentError);
    expect(
      () => GameActivityType.fromId('maze'),
      throwsArgumentError,
      reason: 'retirado en ADR-0028',
    );
    expect(GameDifficulty.fromId('medium'), GameDifficulty.medium);
    expect(GameDifficulty.fromId('extrema'), isNull);
  });

  test('un reto de clasificar encuentra sus categorías', () {
    final config = sampleReportCheck();

    expect(config.category('safe_first')?.label, 'Aléjate y luego repórtalo');
    expect(config.category('compartir'), isNull);
    expect(config.followUp, ClassifyFollowUp.report);
    expect(ClassifyFollowUp.fromId('compartir'), isNull);
  });

  test('el Limpiador sin tiempo en el contenido no tiene penalización', () {
    final config = RiverCleanerConfig(
      goal: 1,
      items: const [
        RiverItem(name: 'Botella', isTrash: true),
        RiverItem(name: 'Pez', isTrash: false),
      ],
    );

    expect(config.timeLimit, isNull);
    expect(config.penalty, Duration.zero);
  });
}
