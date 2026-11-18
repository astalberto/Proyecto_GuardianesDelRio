import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/events/progress_event.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/features/missions/domain/entities/mission.dart';
import 'package:guardianes_del_rio/features/missions/domain/repositories/mission_repository.dart';
import 'package:guardianes_del_rio/features/missions/domain/usecases/get_active_missions_usecase.dart';
import 'package:mocktail/mocktail.dart';

class _MockMissionRepository extends Mock implements MissionRepository {}

Mission _mission(String id, MissionKind kind, {required int endsInDays}) {
  final start = DateTime(2026, 11, 16);
  return Mission(
    id: id,
    title: id,
    description: '',
    kind: kind,
    goal: const MissionGoal(
      eventType: ProgressEventType.lessonCompleted,
      count: 1,
    ),
    rewardPoints: 10,
    startsAt: start,
    endsAt: start.add(Duration(days: endsInDays)),
  );
}

void main() {
  late _MockMissionRepository repository;
  late GetActiveMissionsUseCase getActiveMissions;

  setUp(() {
    repository = _MockMissionRepository();
    getActiveMissions = GetActiveMissionsUseCase(repository);
  });

  test(
    'primero el reto diario; dentro de cada tipo, la que vence antes',
    () async {
      when(() => repository.getActiveMissions()).thenAnswer(
        (_) async => [
          _mission('especial', MissionKind.special, endsInDays: 30),
          _mission('semanal-larga', MissionKind.weekly, endsInDays: 7),
          _mission('diaria', MissionKind.daily, endsInDays: 1),
          _mission('semanal-corta', MissionKind.weekly, endsInDays: 3),
        ],
      );

      final missions = await getActiveMissions();

      expect(missions.map((m) => m.id), [
        'diaria',
        'semanal-corta',
        'semanal-larga',
        'especial',
      ]);
    },
  );

  test('propaga el Failure del repositorio', () async {
    when(() => repository.getActiveMissions())
        .thenAnswer((_) => Future.error(const NetworkFailure()));

    await expectLater(getActiveMissions(), throwsA(isA<NetworkFailure>()));
  });
}
