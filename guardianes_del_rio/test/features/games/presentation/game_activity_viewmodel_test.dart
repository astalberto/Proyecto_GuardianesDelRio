import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/events/event_result.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/core/core_providers.dart';
import 'package:guardianes_del_rio/core/domain/events/progress_event.dart';
import 'package:guardianes_del_rio/core/domain/repositories/progress_event_repository.dart';
import 'package:guardianes_del_rio/features/games/games_providers.dart';
import 'package:guardianes_del_rio/features/games/presentation/viewmodels/game_activity_viewmodel.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fake_game_repository.dart';
import '../../../helpers/fake_session.dart';

class _MockEvents extends Mock implements ProgressEventRepository {}

void main() {
  late _MockEvents events;
  late ProviderContainer container;
  const id = 'A5-wordsearch';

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

  setUp(() {
    events = _MockEvents();
    container = ProviderContainer.test(
      overrides: [
        gameRepositoryProvider.overrideWithValue(FakeGameRepository()),
        progressEventRepositoryProvider.overrideWithValue(events),
        sessionRepositoryProvider.overrideWithValue(const FakeSession()),
      ],
      retry: (_, _) => null,
    );
  });

  void answer(Future<EventResult> Function() result) =>
      when(() => events.submit(any())).thenAnswer((_) => result());

  Future<GameActivityViewModel> load() async {
    container.listen(gameActivityViewModelProvider(id), (_, _) {});
    await container.read(gameActivityViewModelProvider(id).future);
    return container.read(gameActivityViewModelProvider(id).notifier);
  }

  GameActivityState current() =>
      container.read(gameActivityViewModelProvider(id)).requireValue;

  EventResult processed(int points) => EventResult(
    status: EventStatus.processed,
    pointsAwarded: points,
    totalPoints: 100 + points,
    level: 2,
    newBadgeIds: const ['primer-juego'],
  );

  test(
    'al terminar guarda una sola vez y resume lo que dio el backend',
    () async {
      answer(() async => processed(30));
      final viewModel = await load();

      expect(await viewModel.complete(), isTrue);
      expect(await viewModel.complete(), isTrue, reason: 'ya terminado');

      verify(() => events.submit(any())).called(1);
      final outcome = current().outcome!;
      expect(outcome.rewards.earned, 30);
      expect(outcome.rewards.pointsBefore, 100);
      expect(outcome.rewards.newBadgeIds, ['primer-juego']);
      expect(outcome.pending, isFalse);
    },
  );

  test('si falla, la partida queda para reintentar', () async {
    answer(() => Future.error(const NetworkFailure()));
    final viewModel = await load();

    expect(await viewModel.complete(), isFalse);
    expect(current().isFinished, isFalse);
    expect(current().saveFailed, isTrue);
    expect(current().saving, isFalse);

    answer(() async => processed(30));
    expect(await viewModel.complete(), isTrue);
    expect(current().saveFailed, isFalse);
  });

  test(
    'si el servidor la rechaza (422), termina sin Gotas XP ni reintento',
    () async {
      answer(() => Future.error(const ValidationFailure('unknown_activity')));
      final viewModel = await load();

      expect(await viewModel.complete(), isTrue);

      final outcome = current().outcome!;
      expect(outcome.rejected, isTrue);
      expect(outcome.pending, isFalse);
      expect(outcome.rewards.earned, 0);
      expect(current().saveFailed, isFalse);
      expect(await viewModel.complete(), isTrue, reason: 'no se reenvía');
      verify(() => events.submit(any())).called(1);
    },
  );

  test('"Jugar otra vez" vuelve al tablero', () async {
    answer(() async => processed(0));
    final viewModel = await load();
    await viewModel.complete();

    viewModel.playAgain();

    expect(current().isFinished, isFalse);
    expect(current().content.activity.id, id);
  });

  test('una actividad que no se puede jugar es un error', () async {
    container.listen(gameActivityViewModelProvider('C7-wordsearch'), (_, _) {});

    await expectLater(
      container.read(gameActivityViewModelProvider('C7-wordsearch').future),
      throwsA(isA<NotFoundFailure>()),
    );
  });
}
