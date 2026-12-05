import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/pump_app.dart';

void main() {
  testWidgets(
    'la lección avanza paso a paso, pide comprobar las preguntas y premia',
    (tester) async {
      final app = await pumpGuardianesApp(
        tester,
        location: AppRoutes.lesson('leccion-inundaciones-1'),
        rules: mvpProgressRules(),
      );
      expect(find.text('Paso 1 de 3'), findsOneWidget);

      // Nivel 2 de lectura plegado (plan §2.2): el texto de la portada del
      // periódico que cita el paso (ADR-0019).
      expect(find.textContaining('crecimiento poblacional'), findsNothing);
      await scrollAndTap(tester, find.text('Saber más'));
      expect(find.textContaining('crecimiento poblacional'), findsOneWidget);

      await scrollAndTap(tester, find.text('Siguiente →'));
      await scrollAndTap(tester, find.text('Siguiente →'));
      expect(find.text('Paso 3 de 3'), findsOneWidget);
      expect(
        find.text('Comprueba tus respuestas para seguir.'),
        findsOneWidget,
      );

      await scrollAndTap(tester, find.text('La basura que tapa su camino'));
      await scrollAndTap(tester, find.text('Comprobar'));
      expect(find.text('¡Correcto!'), findsOneWidget);

      await scrollAndTap(tester, find.text('Terminar lección'));

      expect(find.text('¡Lección completada!'), findsOneWidget);
      // Respuesta 2 + lección 30.
      expect(find.textContaining('+32'), findsOneWidget);
      await scrollTo(tester, find.text('Nueva insignia: Lector del río'));
      expect(find.text('Nueva insignia: Lector del río'), findsOneWidget);

      // La trivia de una lección se queda en la rama de Inicio (ADR-0036).
      await scrollAndTap(tester, find.text('Hacer la trivia →'));
      expect(app.location, AppRoutes.lessonTrivia('leccion-inundaciones-1'));
    },
  );

  testWidgets('volver al paso anterior no pierde lo respondido', (
    tester,
  ) async {
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.lesson('leccion-inundaciones-1'),
    );
    await scrollAndTap(tester, find.text('Siguiente →'));
    expect(find.text('Paso 2 de 3'), findsOneWidget);

    await scrollAndTap(tester, find.text('← Paso anterior'));
    expect(find.text('Paso 1 de 3'), findsOneWidget);
  });
}
