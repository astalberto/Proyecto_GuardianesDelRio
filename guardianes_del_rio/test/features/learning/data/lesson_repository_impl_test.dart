import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/data/content/content_assets.dart';
import 'package:guardianes_del_rio/core/data/content/content_source.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/features/learning/data/lesson_mappers.dart';
import 'package:guardianes_del_rio/features/learning/data/repositories/lesson_repository_impl.dart';
import 'package:guardianes_del_rio/features/learning/domain/entities/lesson.dart';
import 'package:guardianes_del_rio/features/learning/domain/entities/question.dart';

/// Contenido que falla la primera vez y después responde.
final class _FlakyContent implements ContentSource {
  _FlakyContent(this.lessons);

  final List<Object?> lessons;
  int calls = 0;

  @override
  Future<Object?> load(String name) async {
    calls++;
    if (calls == 1) throw StateError('sin conexión');
    return lessons;
  }
}

Map<String, dynamic> _lesson({List<Object?>? steps}) => {
  'id': 'leccion-a',
  'title': 'El parque',
  'difficulty': 'easy',
  'order': 1,
  'steps':
      steps ??
      [
        {
          'type': 'text',
          'text': 'El río pasa por el parque. Allí juegan.',
          'moreInfo': 'Del periódico.',
        },
        {
          'type': 'question_block',
          'questionIds': ['q-1'],
        },
      ],
  'questions': [
    {
      'id': 'q-1',
      'type': 'true_false',
      'text': 'El río necesita cuidado.',
      'options': ['Verdadero', 'Falso'],
      'correctIndex': 0,
      'feedbackCorrect': '¡Exacto!',
      'feedbackWrong': '¡Casi!',
      'difficulty': 'easy',
    },
  ],
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('con el contenido real de assets/content/', () {
    late LessonRepositoryImpl repository;

    setUp(() => repository = LessonRepositoryImpl(ContentAssets(rootBundle)));

    test('ordena las lecciones y filtra por río', () async {
      final all = await repository.getLessons();
      final zamora = await repository.getLessons(riverId: 'zamora');

      expect(all.map((l) => l.id), [
        'leccion-malacatos-1',
        'leccion-zamora-1',
        'leccion-inundaciones-1',
        'leccion-capuli-1',
        'leccion-puerta-ciudad-1',
        'leccion-mayorista-1',
        'leccion-sauces-1',
        'leccion-capuli-2',
        'leccion-supermaxi-1',
        'leccion-leon-1',
        'leccion-la-paz-1',
        'leccion-amable-maria-1',
        'leccion-comil-1',
        'leccion-sauces-norte-1',
      ]);
      expect(zamora.map((l) => l.id), [
        'leccion-zamora-1',
        'leccion-mayorista-1',
        'leccion-sauces-1',
        'leccion-la-paz-1',
        'leccion-amable-maria-1',
        'leccion-comil-1',
        'leccion-sauces-norte-1',
      ]);
    });

    test(
      'las preguntas siguen el orden de los bloques de la lección',
      () async {
        final lesson = await repository.getLesson('leccion-malacatos-1');
        final questions = await repository.getQuestions('leccion-malacatos-1');

        expect(questions.map((q) => q.id), lesson.questionIds);
        expect(questions.map((q) => q.type), [
          QuestionType.multipleChoice,
          QuestionType.multipleChoice,
          QuestionType.multipleChoice,
          QuestionType.multipleChoice,
        ]);
        expect(questions.first.isCorrect(1), isTrue);
      },
    );

    test('cada paso de texto trae el "Saber más" del periódico', () async {
      for (final summary in await repository.getLessons()) {
        final lesson = await repository.getLesson(summary.id);
        final texts = lesson.steps.whereType<TextStep>().toList();

        expect(texts, isNotEmpty, reason: summary.id);
        for (final step in texts) {
          expect(step.moreInfo, isNotEmpty, reason: step.text);
          final sentences = step.text
              .split(RegExp(r'(?<=[.!?])\s+'))
              .where((s) => s.trim().isNotEmpty);
          expect(sentences.length, inInclusiveRange(2, 4), reason: step.text);
        }
      }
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
  });

  test('un fallo al leer no se recuerda: el reintento vuelve a leer', () async {
    final content = _FlakyContent([_lesson()]);
    final repository = LessonRepositoryImpl(content);

    await expectLater(repository.getLessons(), throwsA(isA<ServerFailure>()));
    final lessons = await repository.getLessons();

    expect(lessons.single.id, 'leccion-a');
    expect(content.calls, 2);
  });

  test('un paso de un tipo desconocido no se lee en silencio', () {
    final json = _lesson(
      steps: [
        {'type': 'video', 'url': 'x'},
      ],
    );

    expect(() => lessonFromJson(json), throwsArgumentError);
  });

  test('las preguntas sin etiquetas quedan con la lista vacía', () {
    final questions = questionsFromJson(_lesson());

    expect(questions['q-1']!.tags, isEmpty);
    expect(questions['q-1']!.type, QuestionType.trueFalse);
  });
}
