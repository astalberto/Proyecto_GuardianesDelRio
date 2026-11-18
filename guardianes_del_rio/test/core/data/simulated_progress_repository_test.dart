import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/data/progress/simulated_progress_repository.dart';
import 'package:guardianes_del_rio/core/domain/events/event_result.dart';
import 'package:guardianes_del_rio/core/domain/events/progress_event.dart';

import '../../helpers/fixtures.dart';

void main() {
  final today = DateTime(2026, 11, 17, 10);
  late InMemoryProgressStore store;
  late SimulatedProgressRepository repository;

  SimulatedProgressRepository build() => SimulatedProgressRepository(
    loadRules: () async => testProgressRules(),
    store: store,
    clock: () => today,
  );

  ProgressEvent quiz() => ProgressEvent.create(
    uid: 'u1',
    type: ProgressEventType.quizCompleted,
    refId: 'leccion-1',
    clientCreatedAt: today,
  );

  setUp(() {
    store = InMemoryProgressStore();
    repository = build();
  });

  test('reenviar el mismo evento no vuelve a dar puntos', () async {
    final first = await repository.submit(quiz());
    final again = await repository.submit(quiz());

    expect(first.status, EventStatus.processed);
    expect(first.pointsAwarded, 20);
    expect(first.newBadgeIds, ['primera-trivia']);
    expect(again.status, EventStatus.duplicate);
    expect(again.pointsAwarded, 0);
    expect(again.totalPoints, 20);
  });

  test('el progreso sobrevive a un reinicio de la app', () async {
    await repository.submit(quiz());

    final progress = await build().watchProgress('u1').first;

    expect(progress.totalPoints, 20);
    expect(progress.quizzesCompleted, 1);
    expect(progress.streakDays, 1);
    expect(progress.unlockedBadges, 1);
  });
}
