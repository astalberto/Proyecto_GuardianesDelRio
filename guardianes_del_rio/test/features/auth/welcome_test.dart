import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/core_providers.dart';
import 'package:guardianes_del_rio/core/data/session/local_session_repository.dart';
import 'package:guardianes_del_rio/core/domain/repositories/session_repository.dart';
import 'package:guardianes_del_rio/core/navigation/app_router.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';
import 'package:guardianes_del_rio/features/auth/domain/usecases/complete_welcome_usecase.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/pump_app.dart';

class _MockSession extends Mock implements SessionRepository {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CompleteWelcomeUseCase', () {
    test('marca la bienvenida como vista', () async {
      final session = _MockSession();
      when(session.markWelcomeSeen).thenAnswer((_) async {});

      await CompleteWelcomeUseCase(session)();

      verify(session.markWelcomeSeen).called(1);
    });

    test('propaga el error si no se puede guardar', () async {
      final session = _MockSession();
      when(session.markWelcomeSeen).thenThrow(StateError('sin espacio'));

      expect(() => CompleteWelcomeUseCase(session)(), throwsStateError);
    });
  });

  group('LocalSessionRepository', () {
    test(
      'recuerda la bienvenida y usa un alias, sin datos personales',
      () async {
        SharedPreferences.setMockInitialValues({});
        final session = LocalSessionRepository(
          await SharedPreferences.getInstance(),
        );
        expect(session.hasSeenWelcome, isFalse);

        await session.markWelcomeSeen();

        expect(session.hasSeenWelcome, isTrue);
        expect(session.currentUser.alias, 'Anónimo');
      },
    );
  });

  testWidgets('en el modo local, "Ya tengo cuenta" explica y deja explorar', (
    tester,
  ) async {
    final app = await pumpGuardianesApp(tester);
    expect(app.read(sessionRepositoryProvider).hasSeenWelcome, isFalse);
    expect(find.text('Continuar con Google'), findsNothing);

    await scrollAndTap(tester, find.text('Ya tengo cuenta'));
    expect(find.text('Esta versión no tiene cuentas'), findsOneWidget);
    await tester.tap(find.text('Explorar sin cuenta →'));
    await tester.pumpAndSettle();

    expect(app.location, AppRoutes.home);
    expect(app.read(sessionRepositoryProvider).hasSeenWelcome, isTrue);
  });

  test('quien ya vio la bienvenida entra directo a Inicio', () async {
    SharedPreferences.setMockInitialValues({'welcome_seen_v1': true});
    final preferences = await SharedPreferences.getInstance();
    final container = ProviderContainer.test(
      overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
    );

    final router = container.read(appRouterProvider);

    expect(router.routeInformationProvider.value.uri.path, AppRoutes.home);
  });
}
