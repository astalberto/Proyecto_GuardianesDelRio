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
      // Sin las 5 retiradas (ADR-0028) y con los 7 retos de la app
      // (ADR-0028 y ADR-0038).
      expect(games.map((game) => game.activities.length), [3, 2, 4, 7]);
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

    test('los Retos ofrecen solo juegos con su descripción', () async {
      final games = await repository.getGames();
      final hub = [for (final game in games) ...game.hubActivities];

      // 6 del periódico y de la app que quedan, 3 retos de ADR-0028 y 3 de
      // ADR-0038.
      expect(hub, hasLength(12));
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

    test('un reto de clasificar lee sus categorías, tarjetas y fuente', () {
      final activity = gameFromJson(
        doc({
          'type': 'report_check',
          'difficulty': 'easy',
          'play': {
            'categories': [
              {'id': 'report', 'label': 'Repórtalo', 'icon': 'report'},
              {'id': 'no_need', 'label': 'No hace falta'},
            ],
            'followUp': 'report',
            'cards': [
              {
                'text': 'Una tubería descarga agua sucia.',
                'answer': 'report',
                'explanation': 'Repórtalo como «Aguas sucias».',
                'sourceLabel': 'Comil (C4)',
              },
            ],
          },
        }),
      ).activities.single;

      final config = activity.config! as ClassifyConfig;
      expect(activity.difficulty, GameDifficulty.easy);
      expect(config.categories.map((category) => category.id), [
        'report',
        'no_need',
      ]);
      expect(config.followUp, ClassifyFollowUp.report);
      expect(config.cards.single.sourceLabel, 'Comil (C4)');
    });

    test('un reto de estimar lee los números como decimales', () {
      final activity = gameFromJson(
        doc({
          'type': 'estimate',
          'play': {
            'questions': [
              {
                'prompt': '¿Cuánta lluvia cayó?',
                'unit': 'l/m²',
                'min': 0,
                'max': 150,
                'step': 1,
                'answer': 76.6,
                'explanation': 'Cayeron 76,6 l/m².',
              },
            ],
          },
        }),
      ).activities.single;

      final question = (activity.config! as EstimateConfig).questions.single;
      expect(question.answer, 76.6);
      expect(question.max, 150.0);
      expect(question.sourceLabel, isNull);
    });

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
              'timeLimitSeconds': 60,
              'penaltySeconds': 3,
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
      expect(config.timeLimit, const Duration(seconds: 60));
      expect(config.penalty, const Duration(seconds: 3));
    });

    test('una actividad sin datos propios no se puede jugar', () {
      final activity = gameFromJson(doc({'type': 'river_cleaner'}))
          .activities
          .single;

      expect(activity.config, isNull);
      expect(activity.isPlayable, isFalse);
    });

    test('enabled: false la deshabilita; si falta, queda habilitada', () {
      Map<String, dynamic> trivia([Map<String, dynamic> extra = const {}]) =>
          doc({'type': 'true_false', 'lessonId': 'leccion-1', ...extra});

      final disabled = gameFromJson(trivia({'enabled': false}));
      final missing = gameFromJson(trivia());

      expect(disabled.activities.single.enabled, isFalse);
      expect(disabled.hubActivities, isEmpty);
      expect(missing.activities.single.enabled, isTrue);
      expect(missing.hubActivities, hasLength(1));
    });

    test('rechaza un tipo desconocido o retirado (ADR-0028)', () {
      expect(() => gameFromJson(doc({'type': 'ajedrez'})), throwsArgumentError);
      expect(() => gameFromJson(doc({'type': 'maze'})), throwsArgumentError);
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
