import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/features/learning/data/repositories/fake_lesson_repository.dart';
import 'package:guardianes_del_rio/features/learning/domain/entities/lesson.dart';

void main() {
  late FakeLessonRepository repository;

  setUp(() => repository = FakeLessonRepository(latency: Duration.zero));

  test(
    'getLessons devuelve las lecciones ordenadas y filtra por río',
    () async {
      final all = await repository.getLessons();
      final zamora = await repository.getLessons(riverId: 'zamora');

      expect(all.map((l) => l.order), orderedEquals([1, 2, 3]));
      expect(zamora.map((l) => l.id), ['leccion-zamora-1']);
    },
  );

  test('getQuestions sigue el orden de los bloques de la lección', () async {
    final lesson = await repository.getLesson('leccion-malacatos-1');
    final questions = await repository.getQuestions('leccion-malacatos-1');

    expect(questions.map((q) => q.id), lesson.questionIds);
    expect(questions.first.isCorrect(questions.first.correctIndex), isTrue);
  });

  test('una lección inexistente lanza NotFoundFailure', () async {
    await expectLater(
      repository.getLesson('no-existe'),
      throwsA(isA<NotFoundFailure>()),
    );
    await expectLater(
      repository.getQuestions('no-existe'),
      throwsA(isA<NotFoundFailure>()),
    );
  });

  test(
    'el texto de nivel 1 cumple la guía de contenido (≤ 4 frases)',
    () async {
      for (final summary in await repository.getLessons()) {
        final lesson = await repository.getLesson(summary.id);
        for (final step in lesson.steps) {
          if (step is! TextStep) continue;
          final sentences = step.text
              .split(RegExp(r'(?<=[.!?])\s+'))
              .where((s) => s.trim().isNotEmpty);
          expect(sentences.length, lessThanOrEqualTo(4), reason: step.text);
        }
      }
    },
  );
}
