import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/repositories/session_repository.dart';
import 'package:guardianes_del_rio/core/navigation/app_router.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';

import '../../helpers/pump_app.dart';
import '../../helpers/test_session.dart';

void main() {
  group('sessionRedirect', () {
    test('mientras la sesión es desconocida, espera en la carga', () {
      expect(
        sessionRedirect(SessionStatus.unknown, AppRoutes.home),
        AppRoutes.loading,
      );
      expect(sessionRedirect(SessionStatus.unknown, AppRoutes.loading), isNull);
    });

    test('sin sesión, solo la Bienvenida y la cuenta escolar', () {
      for (final location in [
        AppRoutes.loading,
        AppRoutes.home,
        AppRoutes.profile,
      ]) {
        expect(
          sessionRedirect(SessionStatus.signedOut, location),
          AppRoutes.welcome,
          reason: location,
        );
      }
      expect(
        sessionRedirect(SessionStatus.signedOut, AppRoutes.welcome),
        isNull,
      );
      expect(
        sessionRedirect(SessionStatus.signedOut, AppRoutes.schoolAccount),
        isNull,
      );
    });

    test('con sesión, la Bienvenida y la carga pasan a Inicio', () {
      for (final location in [
        AppRoutes.welcome,
        AppRoutes.schoolAccount,
        AppRoutes.loading,
      ]) {
        expect(
          sessionRedirect(SessionStatus.signedIn, location),
          AppRoutes.home,
          reason: location,
        );
      }
      expect(sessionRedirect(SessionStatus.signedIn, AppRoutes.map), isNull);
    });

    test('el sistema de diseño se abre con o sin sesión', () {
      for (final status in SessionStatus.values) {
        expect(sessionRedirect(status, AppRoutes.designSystem), isNull);
      }
    });
  });

  testWidgets(
    'quien vuelve espera en la carga y entra a Inicio, no a la Bienvenida',
    (tester) async {
      // Sin animaciones, la ruta de carga se puede asentar en la prueba.
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final session = TestSession(status: SessionStatus.unknown);

      final app = await pumpGuardianesApp(tester, session: session);
      expect(app.location, AppRoutes.loading);
      expect(find.text('Preparando tu aventura…'), findsOneWidget);

      session.emit(SessionStatus.signedIn);
      await tester.pumpAndSettle();

      expect(app.location, AppRoutes.home);
    },
  );

  testWidgets('sin sesión, cualquier pantalla lleva a la Bienvenida', (
    tester,
  ) async {
    final app = await pumpGuardianesApp(tester);

    app.router.go(AppRoutes.profile);
    await tester.pumpAndSettle();

    expect(app.location, AppRoutes.welcome);
  });
}
