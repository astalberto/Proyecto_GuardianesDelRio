import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/events/progress_event.dart';
import 'package:guardianes_del_rio/features/missions/data/repositories/fake_mission_repository.dart';
import 'package:guardianes_del_rio/features/missions/domain/entities/mission.dart';
import 'package:guardianes_del_rio/features/missions/domain/entities/mission_progress.dart';

void main() {
  final mission = Mission(
    id: 'daily_20261114',
    title: 'Reto diario',
    description: 'Responde 3 preguntas.',
    kind: MissionKind.daily,
    goal: const MissionGoal(
      eventType: ProgressEventType.questionAnswered,
      count: 3,
    ),
    rewardPoints: 50,
    startsAt: DateTime(2026, 11, 14),
    endsAt: DateTime(2026, 11, 15),
  );

  test('isActiveAt incluye el inicio y excluye el fin', () {
    expect(mission.isActiveAt(DateTime(2026, 11, 14)), isTrue);
    expect(mission.isActiveAt(DateTime(2026, 11, 14, 23, 59)), isTrue);
    expect(mission.isActiveAt(DateTime(2026, 11, 15)), isFalse);
    expect(mission.isActiveAt(DateTime(2026, 11, 13, 23, 59)), isFalse);
  });

  test('MissionProgress no pasa de la meta y la completa el backend', () {
    final inProgress = MissionProgress(currentByMission: {mission.id: 7});
    final completed = MissionProgress(completedMissionIds: {mission.id});

    expect(inProgress.currentFor(mission), 3);
    expect(inProgress.isCompleted(mission), isFalse);
    expect(completed.currentFor(mission), 3);
    expect(completed.isCompleted(mission), isTrue);
    expect(MissionProgress().currentFor(mission), 0);
  });

  test('FakeMissionRepository solo devuelve misiones vigentes', () async {
    final now = DateTime(2026, 11, 18, 15); // miércoles
    final repository = FakeMissionRepository(
      latency: Duration.zero,
      clock: () => now,
    );

    final missions = await repository.getActiveMissions();
    final progress = await repository.watchMissionProgress('u123').first;

    expect(missions.map((m) => m.id), contains('daily_20261118'));
    expect(missions.map((m) => m.id), isNot(contains('mision-semana-pasada')));
    expect(missions.every((m) => m.isActiveAt(now)), isTrue);
    final daily = missions.firstWhere((m) => m.kind == MissionKind.daily);
    expect(progress.currentFor(daily), 1);
  });
}
