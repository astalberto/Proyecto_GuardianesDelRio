import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/data/progress/simulated_progress_repository.dart';
import 'package:guardianes_del_rio/core/domain/entities/player_progress.dart';
import 'package:guardianes_del_rio/core/domain/events/event_result.dart';
import 'package:guardianes_del_rio/core/domain/events/progress_event.dart';
import 'package:guardianes_del_rio/core/domain/repositories/progress_event_repository.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/features/learning/data/repositories/quiz_repository_impl.dart';
import 'package:guardianes_del_rio/features/learning/domain/entities/quiz.dart';

import '../../../helpers/fake_session.dart';
import '../../../helpers/fixtures.dart';

/// Sin conexión con la API: todo queda en la cola del teléfono.
final class _OfflineProgress implements ProgressEventRepository {
  @override
  Future<EventResult> submit(ProgressEvent event) async => EventResult(
    status: EventStatus.pending,
    pointsAwarded: 0,
    totalPoints: 120,
    level: 2,
  );

  @override
  Stream<PlayerProgress> watchProgress(String uid) => const Stream.empty();

  @override
  Future<void> sendPending(String uid) async {}

  @override
  int pendingCount(String uid) => 1;
}

void main() {
  late QuizRepositoryImpl repository;

  setUp(() {
    final now = DateTime(2026, 11, 18, 9);
    repository = QuizRepositoryImpl(
      SimulatedProgressRepository(
        loadRules: () async => mvpProgressRules(),
        store: InMemoryProgressStore(),
        clock: () => now,
      ),
      const FakeSession(),
      clock: () => now,
    );
  });

  QuizSubmission submission() => QuizSubmission(
    lessonId: 'leccion-malacatos-1',
    answers: const [QuizAnswer(questionId: 'q-sauce', selectedIndex: 0)],
  );

  test('envía quiz_completed y el mismo día no vuelve a puntuar', () async {
    final first = await repository.submitQuiz(submission());
    final again = await repository.submitQuiz(submission());

    expect(first.status, QuizSubmissionStatus.processed);
    expect(first.pointsAwarded, 20);
    expect(first.totalPoints, 20);
    expect(first.newBadgeIds, ['primera-trivia']);
    expect(again.status, QuizSubmissionStatus.duplicate);
    expect(again.pointsAwarded, 0);
  });

  test('sin conexión, la trivia queda pendiente y todavía no suma', () async {
    final offline = QuizRepositoryImpl(_OfflineProgress(), const FakeSession());

    final result = await offline.submitQuiz(submission());

    expect(result.status, QuizSubmissionStatus.pending);
    expect((result.pointsAwarded, result.totalPoints), (0, 120));
  });

  test('un quiz sin respuestas lanza ValidationFailure', () async {
    await expectLater(
      repository.submitQuiz(
        QuizSubmission(lessonId: 'leccion-malacatos-1', answers: const []),
      ),
      throwsA(isA<ValidationFailure>()),
    );
  });
}
