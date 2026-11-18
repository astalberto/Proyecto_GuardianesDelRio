import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/features/learning/data/repositories/fake_quiz_repository.dart';
import 'package:guardianes_del_rio/features/learning/domain/entities/quiz.dart';

void main() {
  var now = DateTime(2026, 11, 14, 10);
  late FakeQuizRepository repository;

  setUp(() {
    now = DateTime(2026, 11, 14, 10);
    repository = FakeQuizRepository(latency: Duration.zero, clock: () => now);
  });

  QuizSubmission submission() => QuizSubmission(
    lessonId: 'leccion-malacatos-1',
    answers: const [QuizAnswer(questionId: 'q-sauce', selectedIndex: 0)],
  );

  test('el mismo quiz el mismo día no vuelve a puntuar', () async {
    final first = await repository.submitQuiz(submission());
    final again = await repository.submitQuiz(submission());
    now = DateTime(2026, 11, 15, 9);
    final nextDay = await repository.submitQuiz(submission());

    expect(first.status, QuizSubmissionStatus.processed);
    expect(first.pointsAwarded, FakeQuizRepository.provisionalPoints);
    expect(again.status, QuizSubmissionStatus.duplicate);
    expect(again.pointsAwarded, 0);
    expect(nextDay.status, QuizSubmissionStatus.processed);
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
