import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/core_providers.dart';
import 'package:guardianes_del_rio/core/domain/entities/player_progress.dart';
import 'package:guardianes_del_rio/core/domain/events/progress_event.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';
import 'package:guardianes_del_rio/features/home/presentation/screens/home_screen.dart';

import '../../helpers/fixtures.dart';
import '../../helpers/pump_app.dart';

PlayerProgress _noProgress() => PlayerProgress(
  totalPoints: 0,
  level: const PlayerLevel(number: 1, name: 'Arcilla', minPoints: 0),
  streakDays: 0,
  lessonsCompleted: 0,
  quizzesCompleted: 0,
  gamesCompleted: 0,
  missionsCompleted: 0,
  badges: const [],
  missions: const [],
);

Future<void> _scrollAndTap(WidgetTester tester, Finder finder) async {
  await scrollTo(tester, finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  group('HomeScreen', () {
    testWidgets('la misión del día lleva a las misiones, en Retos', (
      tester,
    ) async {
      final app = await pumpGuardianesApp(
        tester,
        location: AppRoutes.home,
        rules: mvpProgressRules(),
      );
      expect(find.text('¡Hola, Anónimo!'), findsOneWidget);
      expect(find.textContaining('Gotas XP'), findsWidgets);
      // Lo que ya está en la barra no se repite (ADR-0037).
      expect(find.text('Mapa de Loja'), findsNothing);
      expect(find.text('Ir a los retos →'), findsNothing);

      await scrollTo(tester, find.textContaining('Misión del día'));
      await _scrollAndTap(tester, find.text('Ver misiones'));
      expect(app.location, AppRoutes.missions);
    });

    testWidgets('"Mis reportes" y "Sigue aprendiendo" abren sus pantallas', (
      tester,
    ) async {
      final app = await pumpGuardianesApp(tester, location: AppRoutes.home);

      // Sin reportes, la tarjeta invita a hacer el primero.
      await _scrollAndTap(tester, find.text('¿Viste algo en el río?'));
      expect(app.location, AppRoutes.newReport);

      app.router.go(AppRoutes.home);
      await tester.pumpAndSettle();
      await _scrollAndTap(tester, find.text('Ver las lecciones'));
      expect(app.location, AppRoutes.explore);
    });

    testWidgets('"Sigue aprendiendo" es su propia sección, con cuántas '
        'lecciones terminaste (E-14)', (tester) async {
      final app = await pumpGuardianesApp(tester, location: AppRoutes.home);

      // Con su título, debajo de "Mis reportes" y no dentro.
      await scrollTo(tester, find.text('Ver las lecciones'));
      expect(find.bySemanticsLabel('Sigue aprendiendo'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Sigue aprendiendo')).dy,
        greaterThan(tester.getTopLeft(find.text('¿Viste algo en el río?')).dy),
      );
      expect(find.text('0 de 14'), findsOneWidget);
      expect(
        find.text('Empieza por la que quieras: cada una suma Gotas XP.'),
        findsOneWidget,
      );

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
      await tester.pumpAndSettle();

      expect(find.text('1 de 14'), findsOneWidget);
      expect(find.text('Te quedan 13 lecciones.'), findsOneWidget);
    });

    testWidgets('no repite lo que ya dicen la cabecera, la barra y los ríos', (
      tester,
    ) async {
      await pumpGuardianesApp(
        tester,
        location: AppRoutes.home,
        rules: mvpProgressRules(),
      );

      // El saludo dice el nivel y cuánto falta, no el total de Gotas XP, que
      // ya está en la cabecera (E-12).
      expect(find.text('¡Hola, Anónimo!'), findsOneWidget);
      expect(find.textContaining('Te faltan'), findsOneWidget);
      expect(find.text('Sigue explorando los ríos de Loja'), findsNothing);
      expect(find.textContaining(' / '), findsNothing);
      // El río destacado y los accesos repetían "Los ríos hoy" y el mapa.
      await scrollTo(tester, find.text('Sigue aprendiendo'));
      expect(find.text('Río destacado'), findsNothing);
      expect(find.text('Accesos rápidos'), findsNothing);
      expect(find.text('Conocer este río →'), findsNothing);
    });

    testWidgets('el saludo lleva a los niveles', (tester) async {
      final app = await pumpGuardianesApp(tester, location: AppRoutes.home);

      expect(find.bySemanticsLabel(RegExp('Ver niveles')), findsOneWidget);
      await tester.tap(find.text('¡Hola, Anónimo!'));
      await tester.pumpAndSettle();
      expect(app.location, AppRoutes.levels);
    });

    testWidgets('si falla el avance, explica y deja reintentar', (
      tester,
    ) async {
      var calls = 0;
      await pumpScreen(
        tester,
        const HomeScreen(),
        overrides: [
          playerProgressProvider.overrideWith(
            (ref) => calls++ == 0
                ? Stream.error(const NetworkFailure())
                : Stream.value(_noProgress()),
          ),
        ],
      );
      expect(find.text('Parece que no hay conexión'), findsOneWidget);

      await tester.tap(find.text('Intentar otra vez'));
      await tester.pumpAndSettle();

      expect(find.text('¡Hola, Anónimo!'), findsOneWidget);
    });
  });
}
