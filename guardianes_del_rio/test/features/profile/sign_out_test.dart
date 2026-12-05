import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/data/progress/simulated_progress_repository.dart';
import 'package:guardianes_del_rio/core/domain/entities/player_progress.dart';
import 'package:guardianes_del_rio/core/domain/events/event_result.dart';
import 'package:guardianes_del_rio/core/domain/events/progress_event.dart';
import 'package:guardianes_del_rio/core/domain/repositories/progress_event_repository.dart';
import 'package:guardianes_del_rio/core/domain/repositories/session_repository.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';

import '../../helpers/fixtures.dart';
import '../../helpers/pump_app.dart';
import '../../helpers/test_session.dart';

/// Progreso simulado con avances que no se pudieron enviar (sin internet).
final class _UnsentProgress implements ProgressEventRepository {
  _UnsentProgress(this.unsent);

  final int unsent;
  int sendAttempts = 0;
  final _inner = SimulatedProgressRepository(
    loadRules: () async => testProgressRules(),
    store: InMemoryProgressStore(),
  );

  @override
  Future<EventResult> submit(ProgressEvent event) => _inner.submit(event);

  @override
  Stream<PlayerProgress> watchProgress(String uid) => _inner.watchProgress(uid);

  @override
  Future<void> sendPending(String uid) async => sendAttempts++;

  @override
  int pendingCount(String uid) => unsent;
}

void main() {
  testWidgets(
    'el invitado cierra sesión desde Cuenta y privacidad, avisado, y vuelve '
    'a la Bienvenida',
    (tester) async {
      final app = await pumpGuardianesApp(
        tester,
        location: AppRoutes.accountSettings,
      );

      await scrollTo(tester, find.text('Cerrar sesión'));
      await scrollAndTap(tester, find.text('Cerrar sesión'));
      expect(find.textContaining('no se puede recuperar'), findsOneWidget);
      await tester.tap(find.text('Quedarme'));
      await tester.pumpAndSettle();
      expect(app.location, AppRoutes.accountSettings);

      await scrollTo(tester, find.text('Cerrar sesión'));
      await scrollAndTap(tester, find.text('Cerrar sesión'));
      await tester.tap(find.text('Cerrar sesión').last);
      await tester.pumpAndSettle();

      expect(app.location, AppRoutes.welcome);
    },
  );

  testWidgets('con avances sin enviar, el invitado sabe que se pierden (D6)', (
    tester,
  ) async {
    final progress = _UnsentProgress(2);
    final app = await pumpGuardianesApp(
      tester,
      location: AppRoutes.accountSettings,
      progress: progress,
    );

    await scrollTo(tester, find.text('Cerrar sesión'));
    await scrollAndTap(tester, find.text('Cerrar sesión'));

    expect(progress.sendAttempts, 1);
    expect(
      find.textContaining('Tienes 2 avances que todavía no se enviaron'),
      findsOneWidget,
    );
    expect(find.textContaining('sin cuenta, se pierden.'), findsOneWidget);
    await tester.tap(find.text('Quedarme'));
    await tester.pumpAndSettle();
    expect(app.location, AppRoutes.accountSettings);
  });

  testWidgets('una cuenta sabe que puede volver a entrar', (tester) async {
    final session = TestSession(status: SessionStatus.signedIn);
    await session.signInWithEmail(
      email: 'nube@escuela.edu.ec',
      password: 'secreta',
    );
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.accountSettings,
      session: session,
    );
    expect(find.text('Tu cuenta').first, findsOneWidget);

    await scrollTo(tester, find.text('Cerrar sesión'));
    await scrollAndTap(tester, find.text('Cerrar sesión'));
    expect(
      find.textContaining('volver a entrar con tu cuenta cuando quieras'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cerrar sesión').last);
    await tester.pumpAndSettle();

    expect(session.signOutCalls, 1);
  });

  testWidgets('una cuenta con un avance sin enviar sabe que se enviará', (
    tester,
  ) async {
    final session = TestSession(status: SessionStatus.signedIn);
    await session.signInWithEmail(
      email: 'nube@escuela.edu.ec',
      password: 'secreta',
    );
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.accountSettings,
      session: session,
      progress: _UnsentProgress(1),
    );

    await scrollTo(tester, find.text('Cerrar sesión'));
    await scrollAndTap(tester, find.text('Cerrar sesión'));

    expect(
      find.textContaining('Tienes un avance que todavía no se envió'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Se enviará cuando vuelvas a entrar'),
      findsOneWidget,
    );
  });
}
