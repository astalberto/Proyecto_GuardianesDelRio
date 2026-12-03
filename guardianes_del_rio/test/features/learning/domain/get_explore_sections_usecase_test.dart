import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/entities/zone.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/features/learning/domain/entities/lesson.dart';
import 'package:guardianes_del_rio/features/learning/domain/repositories/lesson_repository.dart';
import 'package:guardianes_del_rio/features/learning/domain/usecases/get_explore_sections_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures.dart';

class _MockLessonRepository extends Mock implements LessonRepository {}

LessonSummary _lesson(String id, int order, {String? sectorId}) =>
    LessonSummary(
      id: id,
      title: 'Lección $id',
      difficulty: Difficulty.easy,
      order: order,
      sectorId: sectorId,
    );

void main() {
  late _MockLessonRepository lessons;
  late GetExploreSectionsUseCase getSections;

  setUp(() {
    lessons = _MockLessonRepository();
    getSections = GetExploreSectionsUseCase(
      lessons,
      FakeRiverRepository(
        sectors: [
          testSector('A3', 'La Tebaida'),
          testSector('B2', 'Puerta de la Ciudad', zone: Zone.center),
          testSector('C1', 'Parque Jipiro', zone: Zone.north),
        ],
      ),
    );
  });

  test('agrupa por zona de sur a norte y deja al final las de toda la '
      'ciudad', () async {
    when(() => lessons.getLessons()).thenAnswer(
      (_) async => [
        _lesson('jipiro', 1, sectorId: 'C1'),
        _lesson('inundaciones', 2),
        _lesson('tebaida', 3, sectorId: 'A3'),
        _lesson('puerta', 4, sectorId: 'B2'),
        _lesson('jipiro-2', 5, sectorId: 'C1'),
        _lesson('sin-catalogo', 6, sectorId: 'Z9'),
      ],
    );

    final sections = await getSections();

    expect(sections.map((s) => s.zone), [
      Zone.south,
      Zone.center,
      Zone.north,
      null,
    ]);
    expect(sections[2].lessons.map((l) => l.lesson.id), [
      'jipiro',
      'jipiro-2',
    ], reason: 'Dentro de la zona sigue el orden de las lecciones');
    expect(sections[0].lessons.single.sectorName, 'La Tebaida');
    expect(sections[3].lessons.map((l) => l.lesson.id), [
      'inundaciones',
      'sin-catalogo',
    ]);
    expect(sections[3].lessons.map((l) => l.sectorName), [null, null]);
  });

  test('sin lecciones no hay secciones', () async {
    when(() => lessons.getLessons()).thenAnswer((_) async => []);

    expect(await getSections(), isEmpty);
  });

  test('propaga el Failure del repositorio', () async {
    when(() => lessons.getLessons())
        .thenAnswer((_) => Future.error(const NetworkFailure()));

    await expectLater(getSections(), throwsA(isA<NetworkFailure>()));
  });
}
