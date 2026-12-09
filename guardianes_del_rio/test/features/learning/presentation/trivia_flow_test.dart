import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/data/progress/simulated_progress_repository.dart';
import 'package:guardianes_del_rio/core/domain/entities/player_progress.dart';
import 'package:guardianes_del_rio/core/domain/events/event_result.dart';
import 'package:guardianes_del_rio/core/domain/events/progress_event.dart';
import 'package:guardianes_del_rio/core/domain/repositories/progress_event_repository.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';
import 'package:guardianes_del_rio/core/widgets/brand_header.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/pump_app.dart';
import '../../../helpers/scripted_progress.dart';

const _lessonId = 'leccion-malacatos-1';

/// Modo servidor sin internet: cada evento queda en la cola del teléfono.
final class _OfflineProgress implements ProgressEventRepository {
  final _inner = SimulatedProgressRepository(
    loadRules: () async => mvpProgressRules(),
    store: InMemoryProgressStore(),
  );
  final _queued = <String>{};

  @override
  Future<EventResult> submit(ProgressEvent event) async {
    _queued.add(event.id);
    return EventResult(
      status: EventStatus.pending,
      pointsAwarded: 0,
      totalPoints: 0,
      level: 1,
    );
  }

  @override
  Stream<PlayerProgress> watchProgress(String uid) => _inner.watchProgress(uid);

  @override
  Future<void> sendPending(String uid) async {}

  @override
  int pendingCount(String uid) => _queued.length;
}

Finder _headerPoints(String text) =>
    find.descendant(of: find.byType(BrandHeader), matching: find.text(text));

/// Responde la pregunta actual tocando [option] y confirmando.
Future<void> _answer(WidgetTester tester, String option) async {
  await scrollAndTap(tester, find.text(option));
  expect(
    find.textContaining('seleccionada · Aún no confirmada'),
    findsOneWidget,
  );
  await scrollAndTap(tester, find.text('Confirmar respuesta'));
}

Future<void> _playWholeTrivia(WidgetTester tester) async {
  await _answer(tester, 'Porque hay comercio y recreación');
  expect(find.text('¡Correcto!'), findsOneWidget);
  await scrollAndTap(tester, find.text('Siguiente pregunta →'));

  expect(find.text('Pregunta 2 de 4'), findsOneWidget);
  await _answer(tester, 'La parte alta, donde están los juegos');
  // Error amable: dice cuál era, sin regañar.
  expect(
    find.text('Era la A: Las zonas bajas, junto al cauce'),
    findsOneWidget,
  );
  await scrollAndTap(tester, find.text('Siguiente pregunta →'));

  await _answer(
    tester,
    'Ayuda a regular el caudal, pero no controla las crecidas fuertes',
  );
  await scrollAndTap(tester, find.text('Siguiente pregunta →'));

  await _answer(tester, 'El eucalipto');
  await scrollAndTap(tester, find.text('Ver mi resultado →'));
}

void main() {
  testWidgets(
    'la trivia corrige al instante y el resultado suma lo que dio el backend',
    (tester) async {
      final app = await pumpGuardianesApp(
        tester,
        location: AppRoutes.trivia(_lessonId),
        rules: mvpProgressRules(),
      );
      expect(find.text('Pregunta 1 de 4'), findsOneWidget);
      expect(find.text('+20 Gotas XP al terminar'), findsOneWidget);

      await _playWholeTrivia(tester);

      expect(app.location, AppRoutes.triviaResult(_lessonId));
      expect(find.text('¡Tu conocimiento suma!'), findsOneWidget);
      expect(find.text('Acertaste 3 de 4 preguntas.'), findsOneWidget);
      // 4 respuestas × 2 + reto diario 50 + trivia 20 = 78.
      expect(find.textContaining('+78'), findsOneWidget);
      await scrollTo(tester, find.text('Nueva insignia: Primera trivia'));
      expect(find.text('Nueva insignia: Primera trivia'), findsOneWidget);
      expect(
        find.text('Misión cumplida: Responde 3 preguntas'),
        findsOneWidget,
      );
      expect(_headerPoints('78 XP'), findsOneWidget, reason: 'Cabecera al día');
    },
  );

  testWidgets('sin internet, el resultado dice que se sumará después', (
    tester,
  ) async {
    final progress = _OfflineProgress();
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.trivia(_lessonId),
      rules: mvpProgressRules(),
      progress: progress,
    );

    await _playWholeTrivia(tester);

    expect(find.text('Acertaste 3 de 4 preguntas.'), findsOneWidget);
    expect(
      find.text('Tus Gotas XP se suman cuando vuelva el internet.'),
      findsOneWidget,
    );
    expect(find.textContaining('Vuelve mañana'), findsNothing);
    await scrollTo(tester, find.text('Sin internet'));
    expect(find.text('Sin internet'), findsOneWidget);
    // Inicio, debajo en la pila, también encola el ingreso del día (ADR-0027).
    expect(
      progress._queued.where((id) => !id.contains('_daily_login_')),
      hasLength(5),
      reason: '4 respuestas y la trivia',
    );
  });

  testWidgets(
    'si el servidor rechaza la trivia (422), muestra el resultado sin invitar '
    'a reintentar',
    (tester) async {
      final app = await pumpGuardianesApp(
        tester,
        location: AppRoutes.trivia(_lessonId),
        rules: mvpProgressRules(),
        progress: ScriptedProgress(rejects: {ProgressEventType.quizCompleted}),
      );

      await _playWholeTrivia(tester);

      expect(find.textContaining('Inténtalo otra vez'), findsNothing);
      expect(app.location, AppRoutes.triviaResult(_lessonId));
      expect(find.text('Acertaste 3 de 4 preguntas.'), findsOneWidget);
      await scrollTo(tester, find.text('No se pudo registrar'));
      expect(
        find.textContaining('terminar esta trivia no sumó Gotas XP'),
        findsOneWidget,
      );
    },
  );

  testWidgets('repetir la trivia el mismo día no suma y lo explica', (
    tester,
  ) async {
    final app = await pumpGuardianesApp(
      tester,
      location: AppRoutes.trivia(_lessonId),
      rules: mvpProgressRules(),
    );
    await _playWholeTrivia(tester);

    app.router.go(AppRoutes.trivia(_lessonId));
    await tester.pumpAndSettle();
    await _playWholeTrivia(tester);

    expect(find.textContaining('Hoy esta trivia ya no suma'), findsOneWidget);
    expect(_headerPoints('78 XP'), findsOneWidget);
  });

  testWidgets('el resultado sin haber jugado invita a jugar', (tester) async {
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.triviaResult(_lessonId),
    );

    expect(find.text('Todavía no hay resultado'), findsOneWidget);
    expect(find.text('Ir a la trivia'), findsOneWidget);
  });
}
