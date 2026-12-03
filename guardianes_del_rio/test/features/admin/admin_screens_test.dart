import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/repositories/session_repository.dart';
import 'package:guardianes_del_rio/core/navigation/app_router.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';
import 'package:guardianes_del_rio/core/widgets/gdr_button.dart';

import '../../helpers/fake_account_repository.dart';
import '../../helpers/fake_admin_repository.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/test_session.dart';

// Perfil de administración (ADR-0029), montado en la app completa a 360 de
// ancho y con el texto al 130 %.

TestSession _signedIn() =>
    TestSession(status: SessionStatus.signedIn, user: TestSession.student);

Future<void> _tap(WidgetTester tester, Finder target) async {
  await scrollTo(tester, target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('un admin ve el panel desde Perfil y sus cuatro secciones', (
    tester,
  ) async {
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.profile,
      session: _signedIn(),
      accounts: FakeAccountRepository(role: 'admin'),
      admin: FakeAdminRepository(),
    );

    await _tap(tester, find.textContaining('Panel de administración'));

    for (final section in [
      'Reportes',
      'Usuarios',
      'Juegos',
      'Preguntas de los quizzes',
    ]) {
      expect(find.text(section), findsOneWidget);
    }
  });

  testWidgets('una cuenta normal no ve el acceso ni entra por la ruta', (
    tester,
  ) async {
    final container = await pumpGuardianesApp(
      tester,
      location: AppRoutes.profile,
      session: _signedIn(),
      accounts: FakeAccountRepository(),
      admin: FakeAdminRepository(),
    );

    expect(find.textContaining('Panel de administración'), findsNothing);

    container.read(appRouterProvider).go(AppRoutes.adminReports);
    await tester.pumpAndSettle();

    expect(find.text('Solo para administradores'), findsOneWidget);
    expect(find.text('Cuenta: cuenta-2'), findsNothing);
  });

  testWidgets('el admin elimina un reporte después de confirmarlo', (
    tester,
  ) async {
    final admin = FakeAdminRepository();
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.adminReports,
      session: _signedIn(),
      accounts: FakeAccountRepository(role: 'admin'),
      admin: admin,
    );

    expect(find.text('2 reportes'), findsOneWidget);
    expect(find.text('Cuenta: cuenta-2'), findsOneWidget);

    await _tap(tester, find.text('Eliminar reporte').first);
    await _tap(tester, find.widgetWithText(GdrButton, 'Eliminar reporte'));

    expect(admin.deletedReports, ['cuenta-2_r1']);
    expect(find.text('1 reporte'), findsOneWidget);
  });

  testWidgets('el admin cambia el estado de un reporte tras confirmarlo', (
    tester,
  ) async {
    final admin = FakeAdminRepository();
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.adminReports,
      session: _signedIn(),
      accounts: FakeAccountRepository(role: 'admin'),
      admin: admin,
    );

    // El segundo reporte (Basura, Recibido).
    await _tap(tester, find.widgetWithText(GdrButton, 'Cambiar estado').last);
    expect(find.text('Cambiar estado'), findsWidgets);
    expect(find.widgetWithText(GdrButton, 'Recibido'), findsNothing);

    await _tap(tester, find.widgetWithText(GdrButton, 'Aprobado'));
    expect(find.text('¿Marcar como "Aprobado"?'), findsOneWidget);

    await _tap(
      tester,
      find.widgetWithText(GdrButton, 'Marcar como "Aprobado"'),
    );

    expect(admin.moderations, [('cuenta-1_r1', 'approved')]);
    expect(find.text('Reporte marcado como "Aprobado".'), findsOneWidget);
    expect(
      find.text('Recibido'),
      findsOneWidget,
    ); // solo queda la pastilla del filtro
  });

  testWidgets('cancelar la confirmación no cambia el estado', (tester) async {
    final admin = FakeAdminRepository();
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.adminReports,
      session: _signedIn(),
      accounts: FakeAccountRepository(role: 'admin'),
      admin: admin,
    );

    await _tap(tester, find.widgetWithText(GdrButton, 'Cambiar estado').last);
    await _tap(tester, find.widgetWithText(GdrButton, 'No publicado'));
    await _tap(tester, find.widgetWithText(GdrButton, 'Cancelar'));

    expect(admin.moderations, isEmpty);
  });

  testWidgets('el filtro muestra solo los reportes de ese estado', (
    tester,
  ) async {
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.adminReports,
      session: _signedIn(),
      accounts: FakeAccountRepository(role: 'admin'),
      admin: FakeAdminRepository(),
    );

    await _tap(tester, find.text('Recibido').first);

    expect(find.text('1 reporte'), findsOneWidget);
    expect(find.text('Basura'), findsOneWidget);
    expect(find.text('Inundación'), findsNothing);
  });

  testWidgets('el admin no ve correos en la lista de cuentas', (tester) async {
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.adminUsers,
      session: _signedIn(),
      accounts: FakeAccountRepository(role: 'admin'),
      admin: FakeAdminRepository(),
    );

    expect(find.text('Río Claro'), findsOneWidget);
    expect(find.text('Admin'), findsOneWidget);
    expect(find.textContaining('@'), findsNothing);
  });

  testWidgets('el admin deshabilita un juego con su interruptor', (
    tester,
  ) async {
    final admin = FakeAdminRepository();
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.adminGames,
      session: _signedIn(),
      accounts: FakeAccountRepository(role: 'admin'),
      admin: admin,
    );

    expect(find.text('Habilitado · A5-wordsearch'), findsOneWidget);

    await _tap(tester, find.byType(Switch).first);

    expect(find.text('Deshabilitado · A5-wordsearch'), findsOneWidget);
    expect(admin.activityList.first.enabled, isFalse);
  });

  testWidgets('el admin edita una pregunta y cambia la correcta', (
    tester,
  ) async {
    final admin = FakeAdminRepository();
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.adminQuizzes,
      session: _signedIn(),
      accounts: FakeAccountRepository(role: 'admin'),
      admin: admin,
    );

    expect(find.text('Malacatos (correcta)'), findsOneWidget);

    await _tap(tester, find.textContaining('Editar pregunta'));
    await tester.enterText(
      find.byType(TextField).first,
      '¿Qué río cruza La Tebaida?',
    );
    await _tap(tester, find.text('Marcar correcta').first);
    await _tap(tester, find.widgetWithText(GdrButton, 'Guardar cambios'));

    expect(admin.lastEdit!.text, '¿Qué río cruza La Tebaida?');
    expect(admin.lastEdit!.correctIndex, 0);
    expect(find.text('Zamora (correcta)'), findsOneWidget);
  });
}
