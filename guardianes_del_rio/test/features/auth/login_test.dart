import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/test_session.dart';

void main() {
  testWidgets('sin conexión, la Bienvenida lo explica y deja reintentar', (
    tester,
  ) async {
    final app = await pumpGuardianesApp(
      tester,
      session: TestSession(guestFailure: const NetworkFailure()),
    );

    await scrollAndTap(tester, find.text('¡Empezar aventura! →'));

    expect(find.textContaining('Parece que no hay conexión'), findsOneWidget);
    expect(find.text('Intentar otra vez →'), findsOneWidget);
    expect(app.location, AppRoutes.welcome);
  });

  testWidgets(
    'con cuentas escolares, "Ya tengo cuenta escolar" abre el ingreso',
    (tester) async {
      final app = await pumpGuardianesApp(tester, session: TestSession());

      await scrollAndTap(tester, find.text('Ya tengo cuenta escolar'));

      expect(app.location, AppRoutes.schoolAccount);
      expect(find.text('Entra con tu cuenta'), findsOneWidget);
    },
  );

  testWidgets('el ingreso explica cada error y entra con la cuenta correcta', (
    tester,
  ) async {
    final app = await pumpGuardianesApp(tester, session: TestSession());
    app.router.go(AppRoutes.schoolAccount);
    await tester.pumpAndSettle();
    final email = find.byType(TextField).at(0);
    final password = find.byType(TextField).at(1);

    await scrollAndTap(tester, find.text('Entrar'));
    expect(
      find.text('Escribe tu correo completo, con @, y tu contraseña.'),
      findsOneWidget,
    );

    await tester.enterText(email, 'nube@escuela.edu.ec');
    await tester.enterText(password, 'otra');
    await scrollAndTap(tester, find.text('Entrar'));
    expect(find.textContaining('no coinciden'), findsOneWidget);
    expect(app.location, AppRoutes.schoolAccount);

    await tester.enterText(password, 'secreta');
    await scrollAndTap(tester, find.text('Entrar'));

    expect(app.location, AppRoutes.home);
  });
}
