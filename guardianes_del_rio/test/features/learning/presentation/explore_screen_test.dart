import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/entities/zone.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';
import 'package:guardianes_del_rio/features/learning/domain/entities/lesson.dart';
import 'package:guardianes_del_rio/features/learning/domain/repositories/lesson_repository.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/packaged_lessons.dart';
import '../../../helpers/pump_app.dart';

class _MockLessonRepository extends Mock implements LessonRepository {}

void main() {
  testWidgets('agrupa las lecciones por zona, con su sector, y abre la que '
      'se toca', (tester) async {
    final app = await pumpGuardianesApp(
      tester,
      location: AppRoutes.explore,
      rivers: FakeRiverRepository(
        sectors: [
          testSector('A2', 'Capulí I'),
          testSector('A3', 'La Tebaida'),
          testSector('B2', 'Puerta de la Ciudad', zone: Zone.center),
          testSector('B3', 'El Mayorista', zone: Zone.center),
          testSector('C1', 'Parque Jipiro', zone: Zone.north),
          testSector('C6', 'Sauces Norte II', zone: Zone.north),
        ],
      ),
    );

    final titles = ['Zona Sur', 'Zona Centro', 'Zona Norte', 'Toda la ciudad'];
    final tops = [
      for (final title in titles) tester.getTopLeft(find.text(title)).dy,
    ];
    expect(tops, [...tops]..sort(), reason: 'De sur a norte, como el agua');
    expect(find.text('2 lecciones'), findsNWidgets(3));
    expect(find.text('1 lección'), findsOneWidget);
    expect(find.text('Sauces Norte II'), findsOneWidget);
    expect(
      find.text('Lección'),
      findsOneWidget,
      reason: 'Solo la lección de toda la ciudad no tiene sector',
    );

    await scrollAndTap(
      tester,
      find.text('Sauces Norte: el agua que vuelve al río'),
    );

    expect(app.location, AppRoutes.lesson('leccion-sauces-1'));
  });

  testWidgets('sin lecciones muestra el estado vacío con salida', (
    tester,
  ) async {
    final repository = _MockLessonRepository();
    when(() => repository.getLessons(riverId: any(named: 'riverId')))
        .thenAnswer((_) async => const <LessonSummary>[]);
    final app = await pumpGuardianesApp(
      tester,
      location: AppRoutes.explore,
      lessons: repository,
    );

    expect(find.text('Pronto habrá lecciones'), findsOneWidget);
    await scrollAndTap(tester, find.text('Volver a Inicio'));
    expect(app.location, AppRoutes.home);
  });

  testWidgets('un error amable permite reintentar sin perder la pantalla', (
    tester,
  ) async {
    final repository = _MockLessonRepository();
    when(() => repository.getLessons(riverId: any(named: 'riverId')))
        .thenAnswer((_) => Future.error(const NetworkFailure()));
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.explore,
      lessons: repository,
    );

    expect(find.text('Parece que no hay conexión'), findsOneWidget);
    expect(find.text('Explora'), findsOneWidget, reason: 'El encabezado sigue');

    when(() => repository.getLessons(riverId: any(named: 'riverId')))
        .thenAnswer((_) => packagedLessonRepository().getLessons());
    await scrollAndTap(tester, find.text('Intentar otra vez'));

    expect(find.text('Parece que no hay conexión'), findsNothing);
    expect(find.text('Zona Sur'), findsOneWidget);
  });
}
