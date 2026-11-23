import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/data/content/content_assets.dart';
import 'package:guardianes_del_rio/core/domain/entities/zone.dart';
import 'package:guardianes_del_rio/core/domain/events/progress_event.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/features/games/data/game_mappers.dart';
import 'package:guardianes_del_rio/features/games/data/repositories/game_repository_impl.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/game.dart';
import 'package:guardianes_del_rio/features/learning/data/repositories/lesson_repository_impl.dart';

final class _FakeBundle extends CachingAssetBundle {
  _FakeBundle(this.text);

  String? text;

  @override
  Future<ByteData> load(String key) async {
    final content = text;
    if (content == null) throw StateError('No existe $key');
    return ByteData.sublistView(utf8.encode(content));
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) =>
      super.loadString(key, cache: false);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('con el contenido real de assets/content/', () {
    late GameRepositoryImpl repository;

    setUp(() => repository = GameRepositoryImpl(ContentAssets(rootBundle)));

    Future<List<GameActivity>> allActivities() async => [
      for (final game in await repository.getGames()) ...game.activities,
    ];

    test('trae las 3 páginas del periódico y la de la app', () async {
      final games = await repository.getGames();

      expect(games.map((game) => game.id), ['A5', 'B4', 'C7', 'GDR']);
      expect(games.map((game) => game.zone), [...Zone.values, null]);
      expect(games.map((game) => game.activities.length), [6, 2, 6, 1]);
      expect(games.last.featured, isTrue);
    });

    test('cada actividad sirve como refId de game_completed', () async {
      for (final game in await repository.getGames()) {
        expect(game.id, isNot(contains('-')));
        for (final activity in game.activities) {
          expect(
            ProgressEvent.gameActivityRefId(
              gameId: game.id,
              activityId: activity.id,
            ),
            activity.id,
          );
        }
      }
    });

    test('las trivias apuntan a lecciones que existen', () async {
      final lessons = LessonRepositoryImpl(ContentAssets(rootBundle));
      final trivias = [
        for (final activity in await allActivities())
          if (activity.config case final TriviaConfig config) config,
      ];

      expect(trivias.map((config) => config.lessonId), [
        'leccion-malacatos-1',
        'leccion-zamora-1',
      ]);
      for (final trivia in trivias) {
        expect(await lessons.getQuestions(trivia.lessonId), isNotEmpty);
      }
    });

    test('la Zona de juegos ofrece solo juegos con su descripción', () async {
      final games = await repository.getGames();
      final hub = [for (final game in games) ...game.hubActivities];

      expect(hub, hasLength(11));
      expect(hub.every((activity) => activity.isPlayable), isTrue);
      for (final activity in hub) {
        expect(activity.type.isGame, isTrue, reason: activity.id);
        expect(activity.description, isNotEmpty, reason: activity.id);
      }
      expect(games[1].hubActivities, isEmpty, reason: 'B4 no trae juegos');
    });

    test('el relato de inseguridad queda marcado como sensible', () async {
      final tale = (await allActivities()).singleWhere(
        (activity) => activity.id == 'B4-night-tale',
      );

      expect(tale.sensitive, isTrue);
      expect(tale.showsInHub, isFalse);
    });

    test('lee los datos de la sopa de letras y del crucigrama', () async {
      final activities = await allActivities();
      final wordSearch =
          activities
                  .singleWhere((activity) => activity.id == 'A5-wordsearch')
                  .config!
              as WordSearchConfig;
      final crossword =
          activities
                  .singleWhere((activity) => activity.id == 'C7-crossword')
                  .config!
              as CrosswordConfig;

      expect(wordSearch.words, hasLength(12));
      expect(wordSearch.grid, hasLength(13));
      expect(crossword.clues, hasLength(6));
      expect(crossword.clues.first.direction, CrosswordDirection.vertical);
    });

    test('filtra por zona y busca por ID', () async {
      final north = await repository.getGames(zone: Zone.north);

      expect(north.single.id, 'C7');
      expect(north.single.closingPhrase, isNotEmpty);
      expect((await repository.getGame('B4')).zone, Zone.center);
      await expectLater(
        repository.getGame('Z9'),
        throwsA(isA<NotFoundFailure>()),
      );
    });
  });

  group('gameFromJson', () {
    Map<String, dynamic> doc(Map<String, dynamic> activity) => {
      'id': 'A5',
      'zoneId': 'sur',
      'title': 'Zona Sur',
      'activities': [
        {'id': 'A5-x', 'title': 'Actividad', ...activity},
      ],
    };

    test('una lección convierte la actividad en trivia jugable', () {
      final activity = gameFromJson(
        doc({'type': 'true_false', 'lessonId': 'leccion-1'}),
      ).activities.single;

      expect(activity.isPlayable, isTrue);
      expect((activity.config! as TriviaConfig).lessonId, 'leccion-1');
    });

    test(
      'la adaptación (play) vuelve jugable una actividad con ilustración',
      () {
        final activity = gameFromJson(
          doc({
            'type': 'maze',
            'requiresImage': true,
            'difficulty': 'easy',
            'play': {
              'maze': ['S.G'],
              'startLabel': 'Lluvia',
              'goalLabel': 'Río',
              'blockLabel': 'Basura',
            },
          }),
        ).activities.single;

        expect(activity.isPlayable, isTrue);
        expect(activity.difficulty, GameDifficulty.easy);
        expect((activity.config! as MazeConfig).rows, ['S.G']);
      },
    );

    test('un juego sin zona se lee como destacado', () {
      final game = gameFromJson({
        'id': 'GDR',
        'title': 'Propios',
        'featured': true,
        'activities': [
          {
            'id': 'GDR-limpiador',
            'type': 'river_cleaner',
            'title': 'Limpiador',
            'play': {
              'goal': 2,
              'items': [
                {'name': 'Botella', 'icon': 'bottle', 'trash': true},
                {'name': 'Pez', 'icon': 'fish', 'trash': false},
              ],
            },
          },
        ],
      });

      expect(game.zone, isNull);
      expect(game.featured, isTrue);
      final config = game.activities.single.config! as RiverCleanerConfig;
      expect(config.items.map((item) => item.isTrash), [true, false]);
    });

    test('una actividad sin datos propios no se puede jugar', () {
      final activity = gameFromJson(
        doc({'type': 'maze', 'requiresImage': true}),
      ).activities.single;

      expect(activity.config, isNull);
      expect(activity.isPlayable, isFalse);
      expect(activity.requiresImage, isTrue);
    });

    test('rechaza un tipo desconocido', () {
      expect(() => gameFromJson(doc({'type': 'ajedrez'})), throwsArgumentError);
    });
  });

  group('cuando el contenido falla', () {
    test('un archivo que falta se convierte en ServerFailure', () async {
      final repository = GameRepositoryImpl(ContentAssets(_FakeBundle(null)));

      await expectLater(repository.getGames(), throwsA(isA<ServerFailure>()));
    });

    test('un tipo desconocido se convierte en ServerFailure', () async {
      final repository = GameRepositoryImpl(
        ContentAssets(
          _FakeBundle(
            '[{"id": "A5", "zoneId": "sur", "title": "T", "activities": '
            '[{"id": "A5-x", "type": "ajedrez", "title": "X"}]}]',
          ),
        ),
      );

      await expectLater(repository.getGames(), throwsA(isA<ServerFailure>()));
    });

    test('un fallo no se recuerda: el reintento vuelve a leer', () async {
      final bundle = _FakeBundle(null);
      final repository = GameRepositoryImpl(ContentAssets(bundle));
      await expectLater(repository.getGames(), throwsA(isA<ServerFailure>()));

      bundle.text = '[]';

      expect(await repository.getGames(), isEmpty);
    });
  });
}
