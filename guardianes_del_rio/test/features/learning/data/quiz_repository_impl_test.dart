import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/data/progress/simulated_progress_repository.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/features/learning/data/repositories/quiz_repository_impl.dart';
import 'package:guardianes_del_rio/features/learning/domain/entities/quiz.dart';

import '../../../helpers/fake_session.dart';
import '../../../helpers/fixtures.dart';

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

  test('un quiz sin respuestas lanza ValidationFailure', () async {
    await expectLater(
      repository.submitQuiz(
        QuizSubmission(lessonId: 'leccion-malacatos-1', answers: const []),
      ),
      throwsA(isA<ValidationFailure>()),
    );
  });
}
