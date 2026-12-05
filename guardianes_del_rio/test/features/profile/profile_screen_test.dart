import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/core_providers.dart';
import 'package:guardianes_del_rio/core/data/account/no_account_repository.dart';
import 'package:guardianes_del_rio/core/domain/entities/player_progress.dart';
import 'package:guardianes_del_rio/core/domain/events/progress_event.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';
import 'package:guardianes_del_rio/features/profile/presentation/screens/account_settings_screen.dart';
import 'package:guardianes_del_rio/features/profile/presentation/screens/profile_screen.dart';

import '../../helpers/fixtures.dart';
import '../../helpers/pump_app.dart';

BadgeStatus _badge(String name, BadgeState state) => BadgeStatus(
  id: name,
  name: name,
  description: 'Descripción de $name.',
  iconName: 'trophy',
  state: state,
  current: state == BadgeState.unlocked ? 1 : 0,
  target: 1,
);

PlayerProgress _progress() => PlayerProgress(
  totalPoints: 120,
  level: const PlayerLevel(
    number: 2,
    name: 'Explorador de Piedra',
    minPoints: 100,
    nextMinPoints: 300,
  ),
  streakDays: 3,
  lessonsCompleted: 2,
  quizzesCompleted: 4,
  gamesCompleted: 0,
  missionsCompleted: 1,
  badges: [
    _badge('Primera trivia', BadgeState.unlocked),
    _badge('Lector del río', BadgeState.locked),
  ],
  missions: const [],
);

Future<void> _scrollAndTap(WidgetTester tester, Finder finder) async {
  await scrollTo(tester, finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('muestra el alias, el nivel, las cifras y las insignias', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      const ProfileScreen(),
      overrides: [
        playerProgressProvider.overrideWith((ref) => Stream.value(_progress())),
      ],
    );

    expect(find.text('Perfil y progreso'), findsOneWidget);
    expect(find.text('Anónimo'), findsOneWidget);
    expect(find.text('Perfil de invitado'), findsOneWidget);
    expect(find.text('Nivel 2 · Explorador de Piedra'), findsOneWidget);
    expect(find.text('3 días'), findsOneWidget);
    expect(find.text('120 / 300'), findsOneWidget);
    // Retos = juegos + trivias (ADR-0037).
    expect(find.bySemanticsLabel('2, lecciones'), findsOneWidget);
    expect(find.bySemanticsLabel('4, retos'), findsOneWidget);
    expect(find.bySemanticsLabel('1, misiones'), findsOneWidget);
    await scrollTo(tester, find.text('1 de 2'));
    expect(find.text('Primera trivia'), findsOneWidget);
  });

  testWidgets('Cuenta y privacidad dice qué datos no se piden', (tester) async {
    await pumpScreen(
      tester,
      const AccountSettingsScreen(),
      overrides: [
        playerProgressProvider.overrideWith((ref) => Stream.value(_progress())),
      ],
    );

    await scrollTo(tester, find.text('Tu privacidad'));

    expect(find.textContaining('No pedimos tu nombre'), findsOneWidget);
    expect(find.textContaining('solo en este teléfono'), findsOneWidget);
  });

  testWidgets(
    'en el modo servidor no dice que el avance queda en el teléfono',
    (tester) async {
      await pumpScreen(
        tester,
        const AccountSettingsScreen(),
        overrides: [
          serverProgressProvider.overrideWithValue(true),
          accountRepositoryProvider.overrideWithValue(
            const NoAccountRepository(),
          ),
          playerProgressProvider.overrideWith(
            (ref) => Stream.value(_progress()),
          ),
        ],
      );

      await scrollTo(tester, find.text('Tu privacidad'));

      expect(find.textContaining('se guarda con tu cuenta'), findsOneWidget);
      expect(find.textContaining('solo en este teléfono'), findsNothing);
      expect(find.textContaining('Nunca mostramos tu correo'), findsOneWidget);
    },
  );

  testWidgets('se actualiza cuando el backend procesa un evento', (
    tester,
  ) async {
    final app = await pumpGuardianesApp(
      tester,
      location: AppRoutes.profile,
      rules: mvpProgressRules(),
    );
    expect(find.bySemanticsLabel('0, retos'), findsOneWidget);

    await app
        .read(progressEventRepositoryProvider)
        .submit(
          ProgressEvent.create(
            uid: app.read(currentUserProvider).uid,
            type: ProgressEventType.quizCompleted,
            refId: 'leccion-malacatos-1',
            clientCreatedAt: DateTime.now(),
          ),
        );
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('1, retos'), findsOneWidget);
    expect(find.text('20 / 100'), findsOneWidget);
    await scrollTo(tester, find.text('1 de 2'));
  });

  testWidgets('sus enlaces abren insignias, mis reportes y la cuenta', (
    tester,
  ) async {
    final app = await pumpGuardianesApp(
      tester,
      location: AppRoutes.profile,
      rules: mvpProgressRules(),
    );
    final destinations = {
      'Ver todas las insignias': AppRoutes.badges,
      'Ver mis reportes': AppRoutes.reports,
      'Cuenta y privacidad': AppRoutes.accountSettings,
    };

    // Misiones vive en Retos y el ranking se borró (ADR-0037).
    expect(find.text('Ver misiones'), findsNothing);
    expect(find.text('Ver el ranking →'), findsNothing);
    for (final MapEntry(key: label, value: location) in destinations.entries) {
      await _scrollAndTap(tester, find.text(label));
      expect(app.location, location);
      app.router.go(AppRoutes.profile);
      await tester.pumpAndSettle();
    }
  });

  testWidgets('si falla el progreso, explica y deja reintentar', (
    tester,
  ) async {
    var attempts = 0;
    await pumpScreen(
      tester,
      const ProfileScreen(),
      overrides: [
        playerProgressProvider.overrideWith((ref) {
          attempts++;
          return attempts == 1
              ? Stream.error(const NetworkFailure())
              : Stream.value(_progress());
        }),
      ],
    );
    expect(find.text('Parece que no hay conexión'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    await tester.tap(find.text('Intentar otra vez'));
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(find.text('Perfil de invitado'), findsOneWidget);
  });
}
