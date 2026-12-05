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

  testWidgets('la barra cambia de sección y Escanear nunca queda activo', (
    tester,
  ) async {
    final app = await pumpGuardianesApp(tester, location: AppRoutes.home);

    await tester.tap(find.text('Retos'));
    await tester.pumpAndSettle();
    expect(find.text('Retos'), findsWidgets);
    expect(selectedTab(tester), 2);

    await tester.tap(find.bySemanticsLabel('Escanear'));
    await tester.pumpAndSettle();
    expect(app.location, AppRoutes.scanner);
    expect(find.text('Escáner QR'), findsOneWidget);
    expect(selectedTab(tester), 0, reason: 'El escáner pertenece a Inicio');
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

    await tester.tap(find.bySemanticsLabel('Volver a Explora'));
    await tester.pumpAndSettle();

    expect(app.location, AppRoutes.explore);
  });

  testWidgets('todas las rutas del estándar se abren sin errores', (
    tester,
  ) async {
    final routes = <String, String>{
      AppRoutes.home: '¡Hola, Anónimo!',
      AppRoutes.waterQuality: 'Sensores y calidad del agua',
      AppRoutes.explore: 'Explora',
      AppRoutes.lesson('leccion-zamora-1'): 'El río Zamora y el Parque Jipiro',
      AppRoutes.missions: 'Misiones ambientales',
      AppRoutes.missionRoute('mision-conoce-malacatos'): 'Mapa del recorrido',
      AppRoutes.scanner: 'Escáner QR',
      AppRoutes.scanCompleted: 'Misión QR completada',
      AppRoutes.map: 'Mapa de cuencas',
      AppRoutes.river('malacatos'): 'Río Malacatos',
      AppRoutes.sector('A3'): 'La Tebaida',
      AppRoutes.reports: 'Mis reportes',
      AppRoutes.newReport: 'Nuevo reporte',
      AppRoutes.reportConfirmation: 'Confirmación',
      AppRoutes.report('abc123'): 'Detalle de reporte',
      AppRoutes.play: 'Retos',
      AppRoutes.trivia('leccion-malacatos-1'):
          'El río Malacatos y el parque La Tebaida',
      AppRoutes.triviaResult('leccion-malacatos-1'): 'Resultado de trivia',
      AppRoutes.game('A5-wordsearch'): 'Sopa de letras',
      AppRoutes.game('GDR-limpiador'): 'Limpiador de Ríos',
      AppRoutes.profile: 'Perfil y progreso',
      AppRoutes.badges: 'Premios e insignias',
      AppRoutes.levels: 'Niveles del río',
      AppRoutes.ranking: 'Ranking',
      AppRoutes.designSystem: 'Sistema de diseño',
    };
    // Con sesión: sin ella, el router lleva todo a la Bienvenida (ADR-0020).
    final app = await pumpGuardianesApp(tester, location: AppRoutes.home);

    for (final MapEntry(key: location, value: title) in routes.entries) {
      app.router.go(location);
      await tester.pumpAndSettle();

      expect(app.location, location);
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
  });
}
