import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/features/learning/domain/entities/lesson.dart';
import 'package:guardianes_del_rio/features/learning/domain/repositories/lesson_repository.dart';
import 'package:guardianes_del_rio/features/learning/domain/usecases/get_lessons_usecase.dart';
import 'package:mocktail/mocktail.dart';

class _MockLessonRepository extends Mock implements LessonRepository {}

void main() {
  late _MockLessonRepository repository;
  late GetLessonsUseCase getLessons;

  setUp(() {
    repository = _MockLessonRepository();
    getLessons = GetLessonsUseCase(repository);
  });

  test('devuelve las lecciones del río pedido', () async {
    const lesson = LessonSummary(
      id: 'leccion-zamora-1',
      title: 'El río Zamora y el Parque Jipiro',
      difficulty: Difficulty.easy,
      order: 2,
      riverId: 'zamora',
    );
    when(() => repository.getLessons(riverId: 'zamora'))
        .thenAnswer((_) async => [lesson]);

    expect(await getLessons(riverId: 'zamora'), [lesson]);
  });

  test('propaga el Failure del repositorio', () async {
    when(() => repository.getLessons(riverId: any(named: 'riverId')))
        .thenAnswer((_) => Future.error(const NetworkFailure()));

    await expectLater(getLessons(), throwsA(isA<NetworkFailure>()));
  });
}
