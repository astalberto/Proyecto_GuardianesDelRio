import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';
import 'package:guardianes_del_rio/core/widgets/gdr_bottom_bar.dart';

import '../../helpers/pump_app.dart';

void main() {
  int selectedTab(WidgetTester tester) =>
      tester.widget<GdrBottomBar>(find.byType(GdrBottomBar)).currentIndex;

  testWidgets('arranca en Bienvenida y entra a Inicio', (tester) async {
    final app = await pumpGuardianesApp(tester);
    expect(find.byType(GdrBottomBar), findsNothing);

    await scrollAndTap(tester, find.text('Explorar sin cuenta'));

    expect(app.location, AppRoutes.home);
    expect(selectedTab(tester), 0);
  });

  testWidgets('la barra cambia de sección y Reportar está en el centro', (
    tester,
  ) async {
    final app = await pumpGuardianesApp(tester, location: AppRoutes.home);

    await tester.tap(find.text('Retos'));
    await tester.pumpAndSettle();
    expect(find.text('Retos'), findsWidgets);
    expect(selectedTab(tester), 3);

    // En el modo local se reporta sin cuenta (ADR-0020).
    await tester.tap(find.bySemanticsLabel('Reportar'));
    await tester.pumpAndSettle();
    expect(app.location, AppRoutes.reports);
    expect(selectedTab(tester), 2);
  });

  testWidgets('el enlace "← Padre" vuelve a la pantalla de origen', (
    tester,
  ) async {
    final app = await pumpGuardianesApp(
      tester,
      location: AppRoutes.lesson('leccion-malacatos-1'),
    );
    expect(
      find.text('El río Malacatos y el parque La Tebaida'),
      findsOneWidget,
    );

    await tester.tap(find.bySemanticsLabel('Volver a Lecciones'));
    await tester.pumpAndSettle();

    expect(app.location, AppRoutes.explore);
  });

  testWidgets('todas las rutas del estándar se abren sin errores', (
    tester,
  ) async {
    final routes = <String, String>{
      AppRoutes.home: '¡Hola, Anónimo!',
      AppRoutes.waterQuality: 'Sensores y calidad del agua',
      AppRoutes.waterQualityFor('zamora'): 'Sensores y calidad del agua',
      AppRoutes.explore: 'Lecciones',
      AppRoutes.lesson('leccion-zamora-1'): 'El río Zamora y el Parque Jipiro',
      AppRoutes.lessonTrivia('leccion-malacatos-1'):
          'El río Malacatos y el parque La Tebaida',
      AppRoutes.lessonTriviaResult('leccion-malacatos-1'):
          'Resultado de trivia',
      AppRoutes.map: 'Mapa de los ríos',
      AppRoutes.river('malacatos'): 'Río Malacatos',
      AppRoutes.sector('A3'): 'La Tebaida',
      AppRoutes.play: 'Retos',
      AppRoutes.missions: 'Misiones ambientales',
      AppRoutes.reports: 'Reportar',
      AppRoutes.newReport: 'Nuevo reporte',
      AppRoutes.reportConfirmation: 'Confirmación',
      AppRoutes.report('abc123'): 'Detalle de reporte',
      AppRoutes.trivia('leccion-malacatos-1'):
          'El río Malacatos y el parque La Tebaida',
      AppRoutes.triviaResult('leccion-malacatos-1'): 'Resultado de trivia',
      AppRoutes.game('A5-wordsearch'): 'Sopa de letras',
      AppRoutes.game('GDR-limpiador'): 'Limpiador de Ríos',
      AppRoutes.profile: 'Perfil y progreso',
      AppRoutes.badges: 'Premios e insignias',
      AppRoutes.levels: 'Niveles del río',
      AppRoutes.accountSettings: 'Cuenta y privacidad',
      AppRoutes.floodNotices: 'Avisos de crecida',
      AppRoutes.designSystem: 'Sistema de diseño',
    };
    // Con sesión: sin ella, el router lleva todo a la Bienvenida (ADR-0020).
    final app = await pumpGuardianesApp(tester, location: AppRoutes.home);

    for (final MapEntry(key: location, value: title) in routes.entries) {
      app.router.go(location);
      await tester.pumpAndSettle();

      expect(app.router.state.uri.toString(), location);
      expect(find.text(title), findsWidgets, reason: location);
      expect(find.text('No encontramos esta pantalla'), findsNothing);
    }
  });

  testWidgets('una ruta desconocida muestra el error amable', (tester) async {
    final app = await pumpGuardianesApp(tester, location: '/no-existe');

    expect(find.text('No encontramos esta pantalla'), findsOneWidget);
    await tester.tap(find.text('Ir a Inicio'));
    await tester.pumpAndSettle();
    expect(app.location, AppRoutes.home);
  });

  test('los IDs se codifican en la ruta', () {
    expect(AppRoutes.sector('A 3/x'), '/mapa/sector/A%203%2Fx');
    expect(
      AppRoutes.waterQualityFor('río 1'),
      '/inicio/calidad-agua?rio=r%C3%ADo+1',
    );
  });
}
