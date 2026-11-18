import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/events/progress_event.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';
import 'package:guardianes_del_rio/features/missions/data/repositories/fake_mission_repository.dart';
import 'package:guardianes_del_rio/features/missions/domain/entities/mission.dart';
import 'package:guardianes_del_rio/features/missions/presentation/widgets/mission_card.dart';

import '../../../helpers/pump_app.dart';

Mission _mission(MissionKind kind, MissionGoal goal) => Mission(
  id: 'm',
  title: 'Misión',
  description: 'Descripción',
  kind: kind,
  goal: goal,
  rewardPoints: 1240,
  startsAt: DateTime(2026, 11, 16),
  endsAt: DateTime(2026, 11, 17),
);

void main() {
  testWidgets('el reto diario va primero y cada misión lleva a su contenido', (
    tester,
  ) async {
    final wednesday = DateTime(2026, 11, 18, 15);
    final app = await pumpGuardianesApp(
      tester,
      location: AppRoutes.missions,
      missions: FakeMissionRepository(
        latency: Duration.zero,
        clock: () => wednesday,
      ),
    );

    expect(find.text('3 activas'), findsOneWidget);
    expect(find.text('Reto diario · +50 Gotas XP'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Responde 3 preguntas')).dy,
      lessThan(tester.getTopLeft(find.text('Explorador del norte')).dy),
    );
    expect(find.text('Guardián de la semana pasada'), findsNothing);

    await scrollAndTap(tester, find.text('Conoce el río Malacatos'));
    expect(app.location, AppRoutes.lesson('leccion-malacatos-1'));
  });

  test('missionDestination lleva a la pantalla donde se cumple la meta', () {
    String? destination(ProgressEventType type, [String? refId]) =>
        missionDestination(
          _mission(
            MissionKind.weekly,
            MissionGoal(eventType: type, count: 1, refId: refId),
          ),
        );

    expect(
      destination(ProgressEventType.lessonCompleted, 'l1'),
      AppRoutes.lesson('l1'),
    );
    expect(destination(ProgressEventType.lessonCompleted), AppRoutes.explore);
    expect(
      destination(ProgressEventType.quizCompleted, 'l1'),
      AppRoutes.trivia('l1'),
    );
    expect(
      destination(ProgressEventType.gameCompleted, 'g1'),
      AppRoutes.game('g1'),
    );
    expect(destination(ProgressEventType.questionAnswered), AppRoutes.play);
    expect(destination(ProgressEventType.missionCompleted), isNull);
  });

  testWidgets('la jornada de limpieza siempre muestra el aviso de seguridad', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MissionCard(
            mission: _mission(
              MissionKind.cleanup,
              const MissionGoal(
                eventType: ProgressEventType.missionCompleted,
                count: 1,
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.textContaining('con una persona adulta'), findsOneWidget);
    expect(find.text('Jornada de limpieza · +1.240 Gotas XP'), findsOneWidget);
    expect(find.text('Empezar →'), findsNothing, reason: 'Sin destino');
  });
}
