import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/repositories/session_repository.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';
import 'package:guardianes_del_rio/core/widgets/gdr_button.dart';

import '../../helpers/fake_account_repository.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/test_session.dart';

// La propia cuenta en Perfil (ADR-0026): alias, verificación, contraseña y
// "Eliminar mi cuenta".

Future<void> _tapButton(WidgetTester tester, String label) async {
  final button = find.widgetWithText(GdrButton, label);
  await scrollTo(tester, button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('el alias del perfil reemplaza al provisional', (tester) async {
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.accountSettings,
      session: TestSession(
        status: SessionStatus.signedIn,
        user: TestSession.student,
      ),
      accounts: FakeAccountRepository(alias: 'Colibrí 4821'),
    );

    expect(find.text('Colibrí 4821'), findsWidgets);
  });

  testWidgets('si el perfil no se pudo crear, lo avisa y deja reintentar', (
    tester,
  ) async {
    final accounts = FakeAccountRepository(
      alias: 'Colibrí 4821',
      watchFailure: const NetworkFailure(),
    );
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.accountSettings,
      session: TestSession(
        status: SessionStatus.signedIn,
        user: TestSession.student,
      ),
      accounts: accounts,
    );

    await scrollTo(tester, find.text('No pudimos cargar tu apodo'));
    expect(find.text('No pudimos cargar tu apodo'), findsOneWidget);

    accounts.watchFailure = null; // la API volvió
    await _tapButton(tester, 'Intentar otra vez');

    expect(find.text('No pudimos cargar tu apodo'), findsNothing);
    expect(find.text('Colibrí 4821'), findsWidgets);
  });

  testWidgets('cambia el alias, y uno no permitido se explica', (tester) async {
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.accountSettings,
      session: TestSession(
        status: SessionStatus.signedIn,
        user: TestSession.student,
      ),
      accounts: FakeAccountRepository(),
    );

    await _tapButton(tester, 'Cambiar alias');
    await tester.enterText(find.byType(TextField).last, 'nube@correo.ec');
    await scrollAndTap(tester, find.text('Guardar alias'));
    expect(find.textContaining('Ese alias no está permitido'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, 'Nube Azul');
    await scrollAndTap(tester, find.text('Guardar alias'));

    expect(find.text('Cambia tu alias'), findsNothing);
    expect(find.text('Nube Azul'), findsWidgets);
    expect(find.textContaining('Listo, ahora eres Nube Azul'), findsOneWidget);
  });

  testWidgets(
    'una cuenta de correo pide el enlace para cambiar la contraseña',
    (tester) async {
      final session = TestSession(
        status: SessionStatus.signedIn,
        user: TestSession.student,
      );
      await pumpGuardianesApp(
        tester,
        location: AppRoutes.accountSettings,
        session: session,
        accounts: FakeAccountRepository(),
      );

      await _tapButton(tester, 'Cambiar contraseña');

      expect(session.passwordResets, [null]); // al correo de la cuenta
      expect(
        find.textContaining('elegir una contraseña nueva'),
        findsOneWidget,
      );
    },
  );

  testWidgets('sin el correo verificado, Perfil lo recuerda', (tester) async {
    final session = TestSession(
      status: SessionStatus.signedIn,
      user: TestSession.unverified,
    );
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.accountSettings,
      session: session,
      accounts: FakeAccountRepository(),
    );

    await scrollTo(tester, find.text('Verifica tu correo'));
    session.verifiedOnRefresh = true;
    await _tapButton(tester, 'Ya lo verifiqué');

    expect(find.textContaining('ya puedes reportar'), findsOneWidget);
    expect(find.text('Verifica tu correo'), findsNothing);
  });

  testWidgets(
    'eliminar la cuenta pide dos confirmaciones y vuelve a la Bienvenida',
    (tester) async {
      final accounts = FakeAccountRepository();
      final session = TestSession(
        status: SessionStatus.signedIn,
        user: TestSession.student,
      );
      final app = await pumpGuardianesApp(
        tester,
        location: AppRoutes.accountSettings,
        session: session,
        accounts: accounts,
      );

      await scrollTo(tester, find.text('Eliminar mi cuenta'));
      await scrollAndTap(tester, find.text('Eliminar mi cuenta'));
      expect(find.text('¿Eliminar tu cuenta?'), findsOneWidget);
      await tester.tap(find.text('No, volver'));
      await tester.pumpAndSettle();
      expect(accounts.deletes, 0);

      await scrollTo(tester, find.text('Eliminar mi cuenta'));
      await scrollAndTap(tester, find.text('Eliminar mi cuenta'));
      await tester.tap(find.text('Sí, continuar'));
      await tester.pumpAndSettle();
      expect(find.text('Esto no se puede deshacer'), findsOneWidget);
      expect(accounts.deletes, 0);
      await tester.tap(find.text('Eliminar mi cuenta para siempre'));
      await tester.pumpAndSettle();

      expect(accounts.deletes, 1);
      expect(session.signOutCalls, 1);
      expect(app.location, AppRoutes.welcome);
    },
  );

  testWidgets('si no se pudo eliminar, lo dice y la cuenta sigue', (
    tester,
  ) async {
    final session = TestSession(
      status: SessionStatus.signedIn,
      user: TestSession.student,
    );
    final app = await pumpGuardianesApp(
      tester,
      location: AppRoutes.accountSettings,
      session: session,
      accounts: FakeAccountRepository(deleteFailure: const NetworkFailure()),
    );

    await scrollTo(tester, find.text('Eliminar mi cuenta'));
    await scrollAndTap(tester, find.text('Eliminar mi cuenta'));
    await tester.tap(find.text('Sí, continuar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eliminar mi cuenta para siempre'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('No pudimos eliminar tu cuenta'),
      findsOneWidget,
    );
    expect(session.signOutCalls, 0);
    expect(app.location, AppRoutes.accountSettings);
  });

  testWidgets('un invitado ve cómo crear su cuenta, sin álbum ni eliminar', (
    tester,
  ) async {
    final app = await pumpGuardianesApp(
      tester,
      location: AppRoutes.profile,
      session: TestSession(status: SessionStatus.signedIn),
    );

    expect(find.text('Exploras sin cuenta'), findsOneWidget);
    expect(find.text('Álbum de insignias'), findsNothing);
    expect(find.text('Eliminar mi cuenta'), findsNothing);

    await scrollAndTap(tester, find.text('Crear cuenta →'));
    expect(app.location, AppRoutes.account);
  });
}
