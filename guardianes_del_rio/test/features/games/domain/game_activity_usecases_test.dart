import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/entities/zone.dart';
import 'package:guardianes_del_rio/core/domain/events/event_result.dart';
import 'package:guardianes_del_rio/core/domain/events/progress_event.dart';
import 'package:guardianes_del_rio/core/domain/repositories/progress_event_repository.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/game.dart';
import 'package:guardianes_del_rio/features/games/domain/repositories/game_repository.dart';
import 'package:guardianes_del_rio/features/games/domain/usecases/game_activity_usecases.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fake_game_repository.dart';
import '../../../helpers/fake_session.dart';

class _MockEvents extends Mock implements ProgressEventRepository {}

final class _SingleGameRepository implements GameRepository {
  _SingleGameRepository(this.game);

  final Game game;

  @override
  Future<List<Game>> getGames({Zone? zone}) async => [game];

  @override
  Future<Game> getGame(String gameId) async => game;
}

void main() {
  setUpAll(() {
    registerFallbackValue(
      ProgressEvent.create(
        uid: 'u',
        type: ProgressEventType.lessonCompleted,
        refId: 'r',
        clientCreatedAt: DateTime(2026),
      ),
    );
  });

  group('GetGameActivityUseCase', () {
    final getActivity = GetGameActivityUseCase(FakeGameRepository());

    test('trae la actividad con su página', () async {
      final content = await getActivity('GDR-estimar');

      expect(content.game.id, 'GDR');
      expect(content.activity.config, isA<EstimateConfig>());
    });

    test('lo que no existe o no se puede jugar es NotFoundFailure', () async {
      for (final id in ['A5-nada', 'Z9-x', 'C7-wordsearch', 'A5-joke']) {
        await expectLater(
          getActivity(id),
          throwsA(isA<NotFoundFailure>()),
          reason: id,
        );
      }
    });
  });

  test('una actividad deshabilitada no se puede abrir por enlace', () async {
    final getActivity = GetGameActivityUseCase(
      _SingleGameRepository(
        Game(
          id: 'X',
          title: 'X',
          featured: true,
          activities: const [
            GameActivity(
              id: 'X-quiz',
              type: GameActivityType.quiz,
              title: 'Trivia',
              enabled: false,
              config: TriviaConfig(lessonId: 'l1'),
            ),
          ],
        ),
      ),
    );

    await expectLater(getActivity('X-quiz'), throwsA(isA<NotFoundFailure>()));
  });

  group('CompleteGameActivityUseCase', () {
    late _MockEvents events;
    late CompleteGameActivityUseCase complete;
    late GameActivityContent content;

    setUp(() async {
      events = _MockEvents();
      complete = CompleteGameActivityUseCase(
        events,
        FakeSession(uid: 'u1'),
        clock: () => DateTime(2026, 11, 20, 10),
      );
      content = await GetGameActivityUseCase(FakeGameRepository())(
        'A5-wordsearch',
      );
    });

    test('emite game_completed por actividad, sin puntos', () async {
      when(() => events.submit(any())).thenAnswer(
        (_) async => EventResult(
          status: EventStatus.processed,
          pointsAwarded: 30,
          totalPoints: 30,
          level: 1,
        ),
      );

      final result = await complete(content);

      expect(result.pointsAwarded, 30);
      final event =
          verify(() => events.submit(captureAny())).captured.single
              as ProgressEvent;
      expect(event.type, ProgressEventType.gameCompleted);
      expect(event.refId, 'A5-wordsearch');
      expect(event.id, 'u1_A5-wordsearch_game_completed_20261120');
      expect(event.payload, isEmpty, reason: 'el cliente no manda puntajes');
    });

    test('propaga el Failure del repositorio', () async {
      when(() => events.submit(any()))
          .thenAnswer((_) => Future.error(const NetworkFailure()));

      await expectLater(complete(content), throwsA(isA<NetworkFailure>()));
    });
  });
}
