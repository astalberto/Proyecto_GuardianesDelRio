import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/core_providers.dart';
import 'package:guardianes_del_rio/core/domain/events/progress_event.dart';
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

Future<void> _scrollUp(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    -150,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('agrupa las lecciones por zona, con su sector, y abre la que '
      'se toca', (tester) async {
    final app = await pumpGuardianesApp(
      tester,
      location: AppRoutes.explore,
      rivers: FakeRiverRepository(
        sectors: [
          testSector('A1', 'Capulí II'),
          testSector('A2', 'Capulí I'),
          testSector('A3', 'La Tebaida'),
          testSector('A4', 'Supermaxi'),
          testSector('B1', 'El León', zone: Zone.center),
          testSector('B2', 'Puerta de la Ciudad', zone: Zone.center),
          testSector('B3', 'El Mayorista', zone: Zone.center),
          testSector('C1', 'Parque Jipiro', zone: Zone.north),
          testSector('C2', 'La Paz', zone: Zone.north),
          testSector('C3', 'Amable María', zone: Zone.north),
          testSector('C4', 'Comil', zone: Zone.north),
          testSector('C5', 'Sauces Norte I', zone: Zone.north),
          testSector('C6', 'Sauces Norte II', zone: Zone.north),
        ],
      ),
    );

    // De sur a norte, como el agua: cada zona aparece al bajar, con su
    // cuenta (las 13 de sectores y la de toda la ciudad).
    for (final (title, count) in [
      ('Zona Sur', '4 lecciones'),
      ('Zona Centro', '3 lecciones'),
      ('Zona Norte', '6 lecciones'),
      ('Toda la ciudad', '1 lección'),
    ]) {
      await scrollTo(tester, find.text(title));
      expect(find.text(title), findsOneWidget);
      expect(find.text(count), findsOneWidget, reason: title);
    }
    // Una fila por lección (enmienda E-11): debajo del título, la
    // dificultad y el sector; la de toda la ciudad no tiene sector.
    await scrollTo(
      tester,
      find.text('¿Por qué se inundan las calles de Loja?'),
    );
    expect(find.text('Media', findRichText: true), findsOneWidget);
    await _scrollUp(
      tester,
      find.text('Media  ·  Sauces Norte II', findRichText: true),
    );

    await scrollAndTap(
      tester,
      find.text('Sauces Norte: el agua que vuelve al río'),
    );

    expect(app.location, AppRoutes.lesson('leccion-sauces-1'));
  });

  testWidgets('arriba dice cuántas lecciones terminaste de todas', (
    tester,
  ) async {
    final app = await pumpGuardianesApp(tester, location: AppRoutes.explore);

    expect(find.text('Tu avance'), findsOneWidget);
    expect(find.text('0 de 14'), findsOneWidget);
    expect(
      find.text('Empieza por la que quieras: cada una suma Gotas XP.'),
      findsOneWidget,
    );

    // Terminar la misma lección dos veces cuenta una (ADR-0041).
    for (var times = 0; times < 2; times++) {
      await app
          .read(progressEventRepositoryProvider)
          .submit(
            ProgressEvent.create(
              uid: app.read(currentUserProvider).uid,
              type: ProgressEventType.lessonCompleted,
              refId: 'leccion-malacatos-1',
              clientCreatedAt: DateTime.now(),
            ),
          );
    }
    await tester.pumpAndSettle();

    expect(find.text('1 de 14'), findsOneWidget);
    expect(find.text('Te faltan 13 lecciones.'), findsOneWidget);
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
    expect(
      find.text('Lecciones'),
      findsOneWidget,
      reason: 'El encabezado sigue',
    );

    when(() => repository.getLessons(riverId: any(named: 'riverId')))
        .thenAnswer((_) => packagedLessonRepository().getLessons());
    await scrollAndTap(tester, find.text('Intentar otra vez'));

    expect(find.text('Parece que no hay conexión'), findsNothing);
    expect(find.text('Zona Sur'), findsOneWidget);
  });
}
