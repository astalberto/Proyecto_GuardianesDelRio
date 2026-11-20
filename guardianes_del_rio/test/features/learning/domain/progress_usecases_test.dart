import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/events/event_result.dart';
import 'package:guardianes_del_rio/core/domain/events/progress_event.dart';
import 'package:guardianes_del_rio/core/domain/repositories/progress_event_repository.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/features/learning/data/repositories/fake_lesson_repository.dart';
import 'package:guardianes_del_rio/features/learning/domain/entities/lesson.dart';
import 'package:guardianes_del_rio/features/learning/domain/entities/question.dart';
import 'package:guardianes_del_rio/features/learning/domain/entities/quiz.dart';
import 'package:guardianes_del_rio/core/domain/events/reward_summary.dart';
import 'package:guardianes_del_rio/features/learning/domain/entities/quiz_rewards.dart';
import 'package:guardianes_del_rio/features/learning/domain/repositories/lesson_repository.dart';
import 'package:guardianes_del_rio/features/learning/domain/usecases/get_quiz_usecase.dart';
import 'package:guardianes_del_rio/features/learning/domain/usecases/progress_usecases.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fake_session.dart';

class _MockEvents extends Mock implements ProgressEventRepository {}

class _MockLessons extends Mock implements LessonRepository {}

EventResult _result({int awarded = 2, int total = 2}) => EventResult(
  status: EventStatus.processed,
  pointsAwarded: awarded,
  totalPoints: total,
  level: 1,
);

final _question = Question(
  id: 'q-sauce',
  text: '¿Qué árbol abunda?',
  type: QuestionType.multipleChoice,
  options: const ['El sauce', 'La palmera'],
  correctIndex: 0,
  feedbackCorrect: '¡Bien!',
  feedbackWrong: '¡Casi!',
  difficulty: Difficulty.easy,
);

void main() {
  final morning = DateTime(2026, 11, 18, 9);
  late _MockEvents events;

  setUpAll(() {
    registerFallbackValue(
      ProgressEvent.create(
        uid: 'x',
        type: ProgressEventType.lessonCompleted,
        refId: 'x',
        clientCreatedAt: morning,
      ),
    );
  });

  setUp(() => events = _MockEvents());

  ProgressEvent captured() =>
      verify(() => events.submit(captureAny())).captured.single
          as ProgressEvent;

  group('AnswerQuestionUseCase', () {
    test('emite question_answered diario con la opción elegida', () async {
      when(() => events.submit(any())).thenAnswer((_) async => _result());

      await AnswerQuestionUseCase(
        events,
        const FakeSession(),
        clock: () => morning,
      )(_question, 1);

      final event = captured();
      expect(event.id, 'u1_q-sauce_question_answered_20261118');
      expect(event.payload, {'selectedIndex': 1});
    });

    test('propaga el Failure del backend', () async {
      when(() => events.submit(any()))
          .thenAnswer((_) => Future.error(const NetworkFailure()));

      await expectLater(
        AnswerQuestionUseCase(events, const FakeSession())(_question, 0),
        throwsA(isA<NetworkFailure>()),
      );
    });
  });

  test(
    'CompleteLessonUseCase emite lesson_completed, una vez en la vida',
    () async {
      when(() => events.submit(any())).thenAnswer((_) async => _result());

      await CompleteLessonUseCase(
        events,
        const FakeSession(),
        clock: () => morning,
      )('leccion-malacatos-1');

      expect(captured().id, 'u1_leccion-malacatos-1_lesson_completed');
    },
  );

  group('GetQuizUseCase', () {
    test(
      'arma la trivia con el título y las preguntas de la lección',
      () async {
        final quiz = await GetQuizUseCase(
          FakeLessonRepository(latency: Duration.zero),
        )('leccion-malacatos-1');

        expect(quiz.title, 'El río Malacatos y el parque La Tebaida');
        expect(quiz.questions, hasLength(3));
      },
    );

    test('una lección sin preguntas lanza NotFoundFailure', () async {
      final lessons = _MockLessons();
      when(() => lessons.getLesson('vacia')).thenAnswer(
        (_) async => Lesson(
          id: 'vacia',
          title: 'Vacía',
          difficulty: Difficulty.easy,
          order: 1,
          steps: const [TextStep('Hola.')],
        ),
      );
      when(() => lessons.getQuestions('vacia')).thenAnswer((_) async => []);

      await expectLater(
        GetQuizUseCase(lessons)('vacia'),
        throwsA(isA<NotFoundFailure>()),
      );
    });
  });

  test('RewardSummary suma lo que decidió el backend, sin calcular', () {
    final summary = const RewardSummary.empty()
        .addEvent(_result(awarded: 2, total: 12))
        .addEvent(
          EventResult(
            status: EventStatus.processed,
            pointsAwarded: 52,
            totalPoints: 64,
            level: 1,
            completedMissionIds: const ['reto_20261118'],
          ),
        )
        .addQuiz(
          QuizResult(
            status: QuizSubmissionStatus.processed,
            pointsAwarded: 20,
            totalPoints: 84,
            newBadgeIds: const ['primera-trivia'],
          ),
        );

    expect(summary.pointsBefore, 10);
    expect(summary.pointsAfter, 84);
    expect(summary.earned, 74);
    expect(summary.newBadgeIds, ['primera-trivia']);
    expect(summary.completedMissionIds, ['reto_20261118']);
    expect(const RewardSummary.empty().earned, 0);
  });
}
