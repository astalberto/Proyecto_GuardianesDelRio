import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/core_providers.dart';
import 'package:guardianes_del_rio/core/domain/entities/player_progress.dart';
import 'package:guardianes_del_rio/core/domain/events/progress_event.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';
import 'package:guardianes_del_rio/core/widgets/gdr_pressable.dart';
import 'package:guardianes_del_rio/features/missions/domain/usecases/watch_missions_usecase.dart';
import 'package:guardianes_del_rio/features/missions/presentation/widgets/mission_card.dart';

import '../../helpers/fixtures.dart';
import '../../helpers/pump_app.dart';

MissionStatus _mission(
  String id,
  MissionCadence cadence, {
  required int endsInDays,
  ProgressEventType type = ProgressEventType.lessonCompleted,
  String? refId,
  int target = 1,
}) {
  final start = DateTime(2026, 11, 16);
  return MissionStatus(
    id: id,
    ruleId: id,
    cadence: cadence,
    title: id,
    description: '',
    eventType: type,
    refId: refId,
    rewardPoints: 10,
    current: 0,
    target: target,
    completed: false,
    startsAt: start,
    endsAt: start.add(Duration(days: endsInDays)),
  );
}

void main() {
  test('primero el reto diario; dentro de cada tipo, la que vence antes', () {
    final sorted = sortMissions([
      _mission('especial', MissionCadence.special, endsInDays: 30),
      _mission('semanal-larga', MissionCadence.weekly, endsInDays: 7),
      _mission('diaria', MissionCadence.daily, endsInDays: 1),
      _mission('semanal-corta', MissionCadence.weekly, endsInDays: 3),
    ]);

    expect(sorted.map((mission) => mission.id), [
      'diaria',
      'semanal-corta',
      'semanal-larga',
      'especial',
    ]);
  });

  test('el avance dice la meta en singular o en plural', () {
    String label(ProgressEventType type, int target) => missionProgressLabel(
      _mission(
        'm',
        MissionCadence.special,
        endsInDays: 1,
        type: type,
        target: target,
      ),
    );

    expect(label(ProgressEventType.lessonCompleted, 1), '0 / 1 lección');
    expect(label(ProgressEventType.quizCompleted, 1), '0 / 1 trivia');
    expect(label(ProgressEventType.questionAnswered, 3), '0 / 3 preguntas');
  });

  test('cada misión lleva a la pantalla donde se cumple', () {
    String? destination(ProgressEventType type, [String? refId]) =>
        missionDestination(
          _mission(
            'm',
            MissionCadence.weekly,
            endsInDays: 1,
            type: type,
            refId: refId,
          ),
        );

    expect(
      destination(ProgressEventType.lessonCompleted, 'l1'),
      AppRoutes.lesson('l1'),
    );
    expect(
      destination(ProgressEventType.quizCompleted, 'l1'),
      AppRoutes.trivia('l1'),
    );
    expect(destination(ProgressEventType.questionAnswered), AppRoutes.play);
    expect(destination(ProgressEventType.missionCompleted), isNull);
  });

  testWidgets('las misiones muestran el avance real y se actualizan solas', (
    tester,
  ) async {
    final app = await pumpGuardianesApp(
      tester,
      location: AppRoutes.missions,
      rules: mvpProgressRules(),
    );

    // Lo que vence pronto, arriba y con su barra (ADR-0041).
    expect(find.text('Para hoy y esta semana'), findsOneWidget);
    expect(find.text('1 por cumplir'), findsOneWidget);
    expect(find.text('0 / 3 preguntas'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Responde 3 preguntas')).dy,
      lessThan(tester.getTopLeft(find.text('Conoce el río Malacatos')).dy),
      reason: 'El reto diario va primero',
    );

    await app
        .read(progressEventRepositoryProvider)
        .submit(
          ProgressEvent.create(
            uid: app.read(currentUserProvider).uid,
            type: ProgressEventType.questionAnswered,
            refId: 'q-sauce',
            clientCreatedAt: DateTime.now(),
          ),
        );
    await tester.pumpAndSettle();
    expect(find.text('1 / 3 preguntas'), findsOneWidget);

    // Las especiales, en una lista compacta con su avance.
    await scrollTo(tester, find.text('Conoce el río Malacatos'));
    expect(find.text('0 de 1 cumplidas'), findsOneWidget);
    expect(
      find.text('0 / 1 lección  ·  +100 Gotas XP', findRichText: true),
      findsOneWidget,
    );
    await scrollAndTap(tester, find.text('Conoce el río Malacatos'));
    expect(app.location, AppRoutes.lesson('leccion-malacatos-1'));
  });

  testWidgets('una especial cumplida lo dice y ya no lleva a la lección', (
    tester,
  ) async {
    final app = await pumpGuardianesApp(
      tester,
      location: AppRoutes.missions,
      rules: mvpProgressRules(),
    );
    await app
        .read(progressEventRepositoryProvider)
        .submit(
          ProgressEvent.create(
            uid: app.read(currentUserProvider).uid,
            type: ProgressEventType.lessonCompleted,
            refId: 'leccion-malacatos-1',
            clientCreatedAt: DateTime.now(),
          ),
        );
    await tester.pumpAndSettle();

    await scrollTo(tester, find.text('Conoce el río Malacatos'));
    expect(find.text('1 de 1 cumplidas'), findsOneWidget);
    expect(
      find.text('¡Misión cumplida!  ·  +100 Gotas XP', findRichText: true),
      findsOneWidget,
    );
    // Ya no es un botón: no lleva a ningún lado.
    expect(
      find.ancestor(
        of: find.text('Conoce el río Malacatos'),
        matching: find.byType(GdrPressable),
      ),
      findsNothing,
    );
  });

  testWidgets('el aviso de seguridad no pide ir con una persona adulta', (
    tester,
  ) async {
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.missions,
      rules: mvpProgressRules(),
    );

    // Enmienda E-02 del estándar: el público ya no es infantil, pero la
    // seguridad física sigue visible (plan §2.1).
    await scrollTo(tester, find.text('Misiones seguras'));
    expect(
      find.textContaining('desde un lugar seguro, sin acercarte al agua'),
      findsOneWidget,
    );
    expect(find.textContaining('persona adulta'), findsNothing);
  });
}
