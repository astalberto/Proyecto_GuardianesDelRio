import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/repositories/session_repository.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';
import 'package:guardianes_del_rio/core/widgets/gdr_button.dart';

import '../../helpers/fake_account_repository.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/test_session.dart';

// Bienvenida y "Entrar / Crear cuenta" con cuentas (ADR-0026). En el modo
// local no hay cuentas: eso lo prueba welcome_test.dart.

Finder _field(int index) => find.byType(TextField).at(index);

/// El botón del formulario, no la pestaña con el mismo texto. Se desplaza
/// antes: la lista no construye lo que queda lejos del borde.
Future<void> _tapButton(WidgetTester tester, String label) async {
  final button = find.widgetWithText(GdrButton, label);
  await scrollTo(tester, button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('la Bienvenida ofrece los cuatro caminos', (tester) async {
    final app = await pumpGuardianesApp(tester, session: TestSession());

    for (final label in [
      'Crear cuenta →',
      'Continuar con Google',
      'Ya tengo cuenta',
      'Explorar sin cuenta',
    ]) {
      await scrollTo(tester, find.text(label));
      expect(find.text(label), findsOneWidget, reason: label);
    }

    await scrollAndTap(tester, find.text('Crear cuenta →'));
    expect(app.location, AppRoutes.account);
    expect(find.text('Crea tu cuenta'), findsOneWidget);
  });

  testWidgets(
    'sin conexión, explorar sin cuenta lo explica y deja reintentar',
    (tester) async {
      final app = await pumpGuardianesApp(
        tester,
        session: TestSession(guestFailure: const NetworkFailure()),
      );

      await scrollAndTap(tester, find.text('Explorar sin cuenta'));

      expect(find.textContaining('Parece que no hay conexión'), findsOneWidget);
      expect(find.text('Intentar otra vez sin cuenta'), findsOneWidget);
      expect(app.location, AppRoutes.welcome);
    },
  );

  testWidgets('entrar con Google desde la Bienvenida lleva a Inicio', (
    tester,
  ) async {
    final session = TestSession();
    final app = await pumpGuardianesApp(tester, session: session);

    await scrollAndTap(tester, find.text('Continuar con Google'));

    expect(app.location, AppRoutes.home);
    expect(session.currentUser.isGuest, isFalse);
  });

  testWidgets('cerrar la ventana de Google no muestra un error', (
    tester,
  ) async {
    final app = await pumpGuardianesApp(
      tester,
      session: TestSession(googleFailure: const CancelledFailure()),
    );

    await scrollAndTap(tester, find.text('Continuar con Google'));

    expect(app.location, AppRoutes.welcome);
    expect(find.textContaining('Algo no salió bien'), findsNothing);
  });

  testWidgets('el ingreso explica cada error y entra con la cuenta correcta', (
    tester,
  ) async {
    final app = await pumpGuardianesApp(tester, session: TestSession());
    app.router.go(AppRoutes.account);
    await tester.pumpAndSettle();
    expect(find.text('Entra con tu cuenta'), findsOneWidget);

    await _tapButton(tester, 'Entrar');
    expect(
      find.text('Escribe tu correo completo, con @, y tu contraseña.'),
      findsOneWidget,
    );

    await tester.enterText(_field(0), 'nube@correo.ec');
    await tester.enterText(_field(1), 'otra');
    await _tapButton(tester, 'Entrar');
    expect(find.textContaining('no coinciden'), findsOneWidget);
    expect(app.location, AppRoutes.account);

    await tester.enterText(_field(1), 'secreta');
    await _tapButton(tester, 'Entrar');

    expect(app.location, AppRoutes.home);
  });

  testWidgets('el registro pide el apodo, valida la contraseña y lo muestra', (
    tester,
  ) async {
    final session = TestSession();
    final accounts = FakeAccountRepository(alias: 'Colibrí 4821');
    final app = await pumpGuardianesApp(
      tester,
      session: session,
      accounts: accounts,
    );
    app.router.go(AppRoutes.accountRegister);
    await tester.pumpAndSettle();
    expect(find.text('Crea tu cuenta'), findsOneWidget);
    expect(find.text('Olvidé mi contraseña'), findsNothing);

    await tester.enterText(_field(1), 'nube@correo.ec');
    await tester.enterText(_field(2), 'secreta');
    await _tapButton(tester, 'Crear cuenta');
    expect(find.textContaining('Elige un apodo'), findsOneWidget);
    expect(session.status, SessionStatus.signedOut);

    await tester.enterText(_field(0), 'Colibrí Veloz');
    await tester.enterText(_field(2), '123');
    await _tapButton(tester, 'Crear cuenta');
    expect(find.textContaining('al menos 6 caracteres'), findsWidgets);
    expect(session.status, SessionStatus.signedOut);

    await tester.enterText(_field(2), 'secreta');
    await _tapButton(tester, 'Crear cuenta');

    expect(app.location, AppRoutes.home);
    expect(session.verificationEmails, 1);
    expect(session.currentUser.isEmailVerified, isFalse);
    expect(accounts.createdProfiles, ['Colibrí Veloz']);
    expect(find.text('¡Hola, Colibrí Veloz!'), findsOneWidget);
  });

  testWidgets('si el correo ya tiene cuenta, dice cómo entrar', (tester) async {
    final app = await pumpGuardianesApp(
      tester,
      session: TestSession(registerFailure: const AccountExistsFailure()),
    );
    app.router.go(AppRoutes.accountRegister);
    await tester.pumpAndSettle();

    await tester.enterText(_field(0), 'Nube');
    await tester.enterText(_field(1), 'nube@correo.ec');
    await tester.enterText(_field(2), 'secreta');
    await _tapButton(tester, 'Crear cuenta');

    expect(
      find.textContaining('Ya hay una cuenta con ese correo'),
      findsOneWidget,
    );
    expect(app.location, AppRoutes.account);
  });

  testWidgets('"Olvidé mi contraseña" envía el enlace al correo escrito', (
    tester,
  ) async {
    final session = TestSession();
    final app = await pumpGuardianesApp(tester, session: session);
    app.router.go(AppRoutes.account);
    await tester.pumpAndSettle();

    await tester.enterText(_field(0), ' nube@correo.ec ');
    await scrollAndTap(tester, find.text('Olvidé mi contraseña'));

    expect(session.passwordResets, ['nube@correo.ec']);
    expect(find.text('Revisa tu correo'), findsOneWidget);
  });

  testWidgets(
    'un invitado abre la pantalla de cuenta y, al registrarse, conserva su uid',
    (tester) async {
      final session = TestSession(status: SessionStatus.signedIn);
      final app = await pumpGuardianesApp(
        tester,
        location: AppRoutes.accountRegister,
        session: session,
      );
      expect(app.location, AppRoutes.account);
      expect(find.bySemanticsLabel('Volver a Inicio'), findsOneWidget);

      await tester.enterText(_field(0), 'Nube');
      await tester.enterText(_field(1), 'nube@correo.ec');
      await tester.enterText(_field(2), 'secreta');
      await _tapButton(tester, 'Crear cuenta');

      expect(app.location, AppRoutes.home);
      expect(session.currentUser.uid, TestSession.guest.uid);
      expect(session.currentUser.isGuest, isFalse);
    },
  );
}
