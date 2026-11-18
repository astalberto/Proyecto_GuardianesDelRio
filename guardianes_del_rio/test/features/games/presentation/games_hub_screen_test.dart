import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';

import '../../../helpers/pump_app.dart';

void main() {
  testWidgets('muestra los juegos por zona, sin zonas vacías', (tester) async {
    await pumpGuardianesApp(tester, location: AppRoutes.play);

    expect(find.text('Zona Sur'), findsOneWidget);
    expect(find.text('Zona Centro'), findsNothing);
    expect(find.text('2 juegos'), findsOneWidget);
    await tester.ensureVisible(find.text('Zona Norte'));
    expect(find.text('3 juegos'), findsOneWidget);
  });

  testWidgets('la trivia abre su ruta y el minijuego la suya', (tester) async {
    final app = await pumpGuardianesApp(tester, location: AppRoutes.play);

    await scrollAndTap(tester, find.text('Trivia del río Malacatos'));
    expect(app.location, AppRoutes.trivia('leccion-malacatos-1'));

    await tester.tap(find.text('← Zona de juegos'));
    await tester.pumpAndSettle();
    await scrollAndTap(
      tester,
      find.text('Crucigrama ecológico del río Zamora'),
    );
    expect(app.location, AppRoutes.game('crucigrama-norte'));
  });
}
