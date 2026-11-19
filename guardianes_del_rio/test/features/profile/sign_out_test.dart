import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/repositories/session_repository.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/test_session.dart';

void main() {
  testWidgets(
    'el invitado cierra sesión desde Perfil, avisado, y vuelve a la Bienvenida',
    (tester) async {
      final app = await pumpGuardianesApp(tester, location: AppRoutes.profile);

      await scrollAndTap(tester, find.text('Cerrar sesión'));
      expect(
        find.textContaining('este avance no se puede recuperar'),
        findsOneWidget,
      );
      await tester.tap(find.text('Quedarme'));
      await tester.pumpAndSettle();
      expect(app.location, AppRoutes.profile);

      await scrollAndTap(tester, find.text('Cerrar sesión'));
      await tester.tap(find.text('Cerrar sesión').last);
      await tester.pumpAndSettle();

      expect(app.location, AppRoutes.welcome);
    },
  );

  testWidgets('una cuenta escolar sabe que puede volver a entrar', (
    tester,
  ) async {
    final session = TestSession(status: SessionStatus.signedIn);
    await session.signInWithEmail(
      email: 'nube@escuela.edu.ec',
      password: 'secreta',
    );
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.profile,
      session: session,
    );
    expect(find.text('Cuenta escolar'), findsOneWidget);

    await scrollAndTap(tester, find.text('Cerrar sesión'));
    expect(
      find.textContaining('volver a entrar con tu cuenta escolar'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cerrar sesión').last);
    await tester.pumpAndSettle();

    expect(session.signOutCalls, 1);
  });
}
