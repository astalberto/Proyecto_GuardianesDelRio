import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/pump_app.dart';

// Las fichas enlazan lo que antes no se alcanzaba (ADR-0037): la lección del
// sector y el estado del río en Eco-Datos.
void main() {
  testWidgets('la ficha del sector abre su lección', (tester) async {
    final app = await pumpGuardianesApp(
      tester,
      location: AppRoutes.sector('A3'),
      rivers: FakeRiverRepository(
        sectors: [
          testSector('A3', 'La Tebaida', lessonId: 'leccion-malacatos-1'),
        ],
      ),
    );

    expect(find.text('Mapa de los ríos'), findsOneWidget);
    await scrollAndTap(tester, find.text('Lección de este sector'));

    expect(app.location, AppRoutes.lesson('leccion-malacatos-1'));
  });

  testWidgets('un sector sin lección no muestra el enlace', (tester) async {
    await pumpGuardianesApp(tester, location: AppRoutes.sector('A3'));

    expect(find.text('Lección de este sector'), findsNothing);
  });

  testWidgets('la ficha del río abre su estado en Eco-Datos', (tester) async {
    final app = await pumpGuardianesApp(
      tester,
      location: AppRoutes.river('zamora'),
    );

    await scrollTo(tester, find.text('Estado de este río'));
    await scrollAndTap(tester, find.text('Estado de este río'));

    expect(
      app.router.state.uri.toString(),
      AppRoutes.waterQualityFor('zamora'),
    );
    // El carrusel y el detalle ya están en el Zamora.
    await scrollTo(tester, find.text('2 de 2'));
    await scrollTo(tester, find.text('Conocer el Río Zamora →'));
  });
}
