import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/repositories/session_repository.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';

import '../../helpers/fake_account_repository.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/test_session.dart';

// "Necesitas una cuenta" (ADR-0026): un invitado no reporta ni juega, y para
// reportar hace falta el correo verificado. En el modo local no hay cuentas
// y todo se abre (lo prueban reports_test.dart y los de juegos).

void main() {
  testWidgets('un invitado que quiere reportar ve cómo crear su cuenta', (
    tester,
  ) async {
    final app = await pumpGuardianesApp(
      tester,
      location: AppRoutes.newReportAt('A3'),
      session: TestSession(status: SessionStatus.signedIn),
    );

    expect(find.text('Necesitas una cuenta'), findsOneWidget);
    expect(find.textContaining('reportar lo que ves'), findsOneWidget);
    expect(find.text('Primero, tu seguridad'), findsNothing);

    await scrollAndTap(tester, find.text('Crear cuenta →'));

    expect(app.location, AppRoutes.account);
    expect(find.text('Crea tu cuenta'), findsOneWidget);
  });

  testWidgets('un invitado tampoco juega, pero lee las lecciones', (
    tester,
  ) async {
    final app = await pumpGuardianesApp(
      tester,
      location: AppRoutes.play,
      session: TestSession(status: SessionStatus.signedIn),
    );
    expect(find.textContaining('hacer retos y ganar Gotas XP'), findsOneWidget);

    app.router.go(AppRoutes.explore);
    await tester.pumpAndSettle();

    expect(find.text('Necesitas una cuenta'), findsNothing);
  });

  testWidgets('desde el aviso, un invitado entra con Google y sigue', (
    tester,
  ) async {
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.play,
      session: TestSession(status: SessionStatus.signedIn),
      accounts: FakeAccountRepository(),
    );

    await scrollAndTap(tester, find.text('Continuar con Google'));

    expect(find.text('Necesitas una cuenta'), findsNothing);
  });

  testWidgets(
    'sin el correo verificado se juega, pero para reportar hay que verificarlo',
    (tester) async {
      final session = TestSession(
        status: SessionStatus.signedIn,
        user: TestSession.unverified,
      );
      final app = await pumpGuardianesApp(
        tester,
        location: AppRoutes.play,
        session: session,
        accounts: FakeAccountRepository(),
      );
      expect(find.text('Necesitas una cuenta'), findsNothing);

      app.router.go(AppRoutes.newReportAt('A3'));
      await tester.pumpAndSettle();
      expect(find.text('Verifica tu correo'), findsOneWidget);

      await scrollAndTap(tester, find.text('Reenviar el correo'));
      expect(session.verificationEmails, 1);
      expect(find.textContaining('Te lo enviamos otra vez'), findsOneWidget);

      await scrollAndTap(tester, find.text('Ya lo verifiqué'));
      expect(
        find.textContaining('Todavía no aparece verificado'),
        findsOneWidget,
      );

      session.verifiedOnRefresh = true;
      await scrollAndTap(tester, find.text('Ya lo verifiqué'));

      expect(find.text('Primero, tu seguridad'), findsOneWidget);
    },
  );
}
