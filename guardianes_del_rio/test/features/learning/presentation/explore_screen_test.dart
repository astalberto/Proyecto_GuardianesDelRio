import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';
import 'package:guardianes_del_rio/features/learning/data/repositories/fake_lesson_repository.dart';
import 'package:guardianes_del_rio/features/learning/domain/entities/lesson.dart';
import 'package:guardianes_del_rio/features/learning/domain/repositories/lesson_repository.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/pump_app.dart';

class _MockLessonRepository extends Mock implements LessonRepository {}

void main() {
  testWidgets('lista las lecciones y abre la que se toca', (tester) async {
    final app = await pumpGuardianesApp(tester, location: AppRoutes.explore);

    expect(find.text('3 disponibles'), findsOneWidget);
    expect(find.text('Fácil'), findsNWidgets(2));
    await scrollAndTap(tester, find.text('El río Zamora y el Parque Jipiro'));

    expect(app.location, AppRoutes.lesson('leccion-zamora-1'));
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
        .thenAnswer(
          (_) => FakeLessonRepository(latency: Duration.zero).getLessons(),
        );
    await scrollAndTap(tester, find.text('Intentar otra vez'));

    expect(find.text('Parece que no hay conexión'), findsNothing);
    expect(find.text('3 disponibles'), findsOneWidget);
  });
}
