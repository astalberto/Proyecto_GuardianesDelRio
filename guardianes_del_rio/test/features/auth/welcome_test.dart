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
        expect(session.currentUser.alias, 'Inti');
      },
    );
  });

  testWidgets('entrar por "Ya tengo cuenta escolar" lleva a Inicio', (
    tester,
  ) async {
    final app = await pumpGuardianesApp(tester);
    expect(app.read(sessionRepositoryProvider).hasSeenWelcome, isFalse);

    await scrollAndTap(tester, find.text('Ya tengo cuenta escolar'));
    expect(find.text('Las cuentas escolares llegan pronto'), findsOneWidget);
    await tester.tap(find.text('Entrar como invitado →'));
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
