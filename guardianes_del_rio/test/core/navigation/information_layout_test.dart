import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';

import '../../helpers/fixtures.dart';
import '../../helpers/pump_app.dart';

// Dónde vive cada cosa después de reorganizar la información (ADR-0037).
void main() {
  testWidgets('Misiones es una sección de Retos y vuelve a Retos', (
    tester,
  ) async {
    final app = await pumpGuardianesApp(
      tester,
      location: AppRoutes.play,
      rules: mvpProgressRules(),
    );

    await scrollTo(tester, find.text('Misiones ambientales'));
    await scrollAndTap(tester, find.text('Misiones ambientales'));
    expect(app.location, AppRoutes.missions);

    await tester.tap(find.bySemanticsLabel('Volver a Retos'));
    await tester.pumpAndSettle();
    expect(app.location, AppRoutes.play);
  });

  testWidgets('la trivia de una lección se queda en Inicio y vuelve a '
      'Lecciones', (tester) async {
    final app = await pumpGuardianesApp(
      tester,
      location: AppRoutes.lessonTrivia('leccion-malacatos-1'),
    );

    await tester.tap(find.bySemanticsLabel('Volver a Lecciones'));
    await tester.pumpAndSettle();
    expect(app.location, AppRoutes.explore);
  });
}
