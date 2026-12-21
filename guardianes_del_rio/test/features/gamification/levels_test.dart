import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/data/progress/progress_rules.dart';
import 'package:guardianes_del_rio/core/data/progress/simulated_progress_repository.dart';
import 'package:guardianes_del_rio/core/domain/entities/player_progress.dart';
import 'package:guardianes_del_rio/core/domain/events/progress_event.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';

import '../../helpers/pump_app.dart';

/// Escalera corta para la prueba, con el tope de lo repetible (ADR-0036).
ProgressRules _rules() => ProgressRules(
  pointsByEvent: const {
    ProgressEventType.questionAnswered: 2,
    ProgressEventType.quizCompleted: 20,
    ProgressEventType.lessonCompleted: 30,
  },
  levels: const [
    LevelRule(
      level: 1,
      name: 'Gota',
      minPoints: 0,
      description: 'Toda corriente empieza con una gota.',
    ),
    LevelRule(
      level: 2,
      name: 'Vertiente',
      minPoints: 50,
      description: 'Aquí nace el agua.',
    ),
    LevelRule(
      level: 3,
      name: 'Quebrada',
      minPoints: 120,
      description: 'Tu curiosidad baja por la ladera.',
    ),
  ],
  repeatCap: RepeatCapRule(
    daily: 25,
    eventTypes: const [
      ProgressEventType.questionAnswered,
      ProgressEventType.quizCompleted,
      ProgressEventType.gameCompleted,
    ],
  ),
  badges: const [],
  missions: const [
    MissionRule(
      id: 'semanal',
      cadence: MissionCadence.weekly,
      title: 'Una trivia en la semana',
      description: 'Completa la trivia del Zamora.',
      eventType: ProgressEventType.quizCompleted,
      refId: 'leccion-zamora-1',
      count: 1,
      rewardPoints: 75,
    ),
    MissionRule(
      id: 'especial',
      cadence: MissionCadence.special,
      title: 'Conoce el Malacatos',
      description: 'Completa la lección del Malacatos.',
      eventType: ProgressEventType.lessonCompleted,
      refId: 'leccion-malacatos-1',
      count: 1,
      rewardPoints: 100,
    ),
  ],
);

final _today = DateTime(2026, 12, 5, 10);

ProgressEvent _event(ProgressEventType type, String refId, DateTime at) =>
    ProgressEvent.create(
      uid: 'u',
      type: type,
      refId: refId,
      clientCreatedAt: at,
    );

/// Progreso local con el reloj en [_today], o en lo que diga [clock].
SimulatedProgressRepository _repository({DateTime Function()? clock}) {
  final repository = SimulatedProgressRepository(
    loadRules: () async => _rules(),
    store: InMemoryProgressStore(),
    clock: clock ?? () => _today,
  );
  addTearDown(repository.dispose);
  return repository;
}

void main() {
  testWidgets(
    'muestra el nivel, lo que falta, la escalera, el tope y cómo ganar, '
    'sin celebrar el nivel con el que se abre',
    (tester) async {
      final progress = _repository();
      await progress.submit(
        _event(ProgressEventType.lessonCompleted, 'leccion-a', _today),
      );
      await progress.submit(
        _event(ProgressEventType.quizCompleted, 'leccion-a', _today),
      );

      await pumpGuardianesApp(
        tester,
        location: AppRoutes.levels,
        rules: _rules(),
        progress: progress,
      );

      expect(find.text('¡Subiste de nivel!'), findsNothing);
      expect(find.text('Niveles del río'), findsOneWidget);
      expect(find.text('Nivel 2 · Vertiente'), findsOneWidget);
      expect(find.text('Aquí nace el agua.'), findsWidgets);
      expect(
        find.text('Te faltan 70 Gotas XP para el Nivel\u00A03 · Quebrada.'),
        findsOneWidget,
      );
      await scrollTo(tester, find.text('Lo nuevo siempre suma'));
      expect(
        find.textContaining(
          'Repetir preguntas, trivias y retos suma hasta 25 Gotas XP por día. '
          'Hoy llevas 0 de 25.',
        ),
        findsOneWidget,
      );
      await scrollTo(tester, find.text('Quebrada'));
      expect(find.text('Vas en el 2 de 3'), findsOneWidget);
      expect(find.text('Logrado'), findsOneWidget);
      expect(find.text('Tu nivel'), findsOneWidget);
      expect(find.text('Por lograr'), findsOneWidget);
      expect(find.text('Desde 120 Gotas XP'), findsOneWidget);
      await scrollTo(tester, find.text('Cumplir una misión'));
      expect(find.text('+20 Gotas XP'), findsOneWidget);
      expect(find.text('Cada trivia, una vez al día'), findsOneWidget);
      expect(find.text('+75 a +100 Gotas XP'), findsOneWidget);
      expect(find.text('Entrar a la app'), findsNothing);
    },
  );

  testWidgets('al llegar al tope de lo repetible lo dice', (tester) async {
    var now = _today.subtract(const Duration(days: 1));
    final progress = _repository(clock: () => now);
    for (final quiz in ['leccion-a', 'leccion-b']) {
      await progress.submit(_event(ProgressEventType.quizCompleted, quiz, now));
    }
    now = _today;
    for (final quiz in ['leccion-a', 'leccion-b']) {
      await progress.submit(_event(ProgressEventType.quizCompleted, quiz, now));
    }

    await pumpGuardianesApp(
      tester,
      location: AppRoutes.levels,
      rules: _rules(),
      progress: progress,
    );

    await scrollTo(tester, find.text('Lo nuevo siempre suma'));
    expect(
      find.textContaining('Hoy ya llegaste al tope: mañana vuelve a sumar.'),
      findsOneWidget,
    );
  });

  testWidgets('subir de nivel se celebra y lleva a los niveles', (
    tester,
  ) async {
    final progress = _repository();
    final app = await pumpGuardianesApp(
      tester,
      location: AppRoutes.home,
      rules: _rules(),
      progress: progress,
    );
    expect(find.text('¡Subiste de nivel!'), findsNothing);

    await progress.submit(
      _event(ProgressEventType.lessonCompleted, 'leccion-a', _today),
    );
    await tester.pumpAndSettle();
    expect(find.text('¡Subiste de nivel!'), findsNothing);

    await progress.submit(
      _event(ProgressEventType.quizCompleted, 'leccion-a', _today),
    );
    await tester.pumpAndSettle();

    expect(find.text('¡Subiste de nivel!'), findsOneWidget);
    final sheet = find.byType(BottomSheet);
    expect(
      find.descendant(of: sheet, matching: find.text('Nivel 2 · Vertiente')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: sheet, matching: find.text('Aquí nace el agua.')),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        'El siguiente es el Nivel\u00A03 · Quebrada, desde 120',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Ver los niveles'));
    await tester.pumpAndSettle();

    expect(find.text('¡Subiste de nivel!'), findsNothing);
    expect(app.location, AppRoutes.levels);
  });

  testWidgets('"Seguir" cierra la celebración y deja la pantalla', (
    tester,
  ) async {
    final progress = _repository();
    final app = await pumpGuardianesApp(
      tester,
      location: AppRoutes.play,
      rules: _rules(),
      progress: progress,
    );

    await progress.submit(
      _event(ProgressEventType.lessonCompleted, 'leccion-malacatos-1', _today),
    );
    await tester.pumpAndSettle();
    // 30 de la lección y 100 de la misión: de la Gota a la Quebrada.
    expect(find.text('Nivel 3 · Quebrada'), findsOneWidget);
    expect(find.textContaining('Es el nivel más alto.'), findsOneWidget);

    await tester.tap(find.text('Seguir'));
    await tester.pumpAndSettle();

    expect(find.text('¡Subiste de nivel!'), findsNothing);
    expect(app.location, AppRoutes.play);
  });

  testWidgets('la tarjeta de Inicio y Perfil llevan a los niveles', (
    tester,
  ) async {
    final app = await pumpGuardianesApp(
      tester,
      location: AppRoutes.home,
      rules: _rules(),
      progress: _repository(),
    );
    expect(
      find.text('Te faltan 50 Gotas XP para el Nivel\u00A02 · Vertiente.'),
      findsOneWidget,
    );

    // En Inicio, toda la tarjeta del saludo (E-12).
    await tester.tap(find.textContaining('¡Hola,'));
    await tester.pumpAndSettle();
    expect(app.location, AppRoutes.levels);

    app.router.go(AppRoutes.profile);
    await tester.pumpAndSettle();
    await scrollAndTap(tester, find.text('Ver niveles →'));
    expect(app.location, AppRoutes.levels);
  });
}
