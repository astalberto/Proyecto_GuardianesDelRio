import '../../../../core/domain/events/progress_event.dart';
import '../../domain/entities/mission.dart';
import '../../domain/entities/mission_progress.dart';
import '../../domain/repositories/mission_repository.dart';

/// Misiones simuladas que apuntan a las lecciones y juegos de los otros fakes
/// (`leccion-malacatos-1`, `sopa-letras-norte`). Las fechas se calculan con
/// [clock] para que siempre haya un reto diario vigente.
final class FakeMissionRepository implements MissionRepository {
  FakeMissionRepository({
    this.latency = const Duration(milliseconds: 300),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final Duration latency;
  final DateTime Function() _clock;

  @override
  Future<List<Mission>> getActiveMissions() async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    final now = _clock();
    return [
      for (final mission in _missions(now))
        if (mission.isActiveAt(now)) mission,
    ];
  }

  @override
  Stream<MissionProgress> watchMissionProgress(String uid) async* {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    yield MissionProgress(currentByMission: {_dailyId(_clock()): 1});
  }

  static String _dailyId(DateTime day) =>
      'daily_${day.year}'
      '${day.month.toString().padLeft(2, '0')}'
      '${day.day.toString().padLeft(2, '0')}';

  static List<Mission> _missions(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final monday = today.subtract(Duration(days: today.weekday - 1));
    return [
      Mission(
        id: _dailyId(today),
        title: 'Responde 3 preguntas',
        description: 'Pon a prueba lo que sabes de los ríos de Loja.',
        kind: MissionKind.daily,
        goal: const MissionGoal(
          eventType: ProgressEventType.questionAnswered,
          count: 3,
        ),
        rewardPoints: 50,
        startsAt: today,
        endsAt: today.add(const Duration(days: 1)),
      ),
      Mission(
        id: 'mision-conoce-malacatos',
        title: 'Conoce el río Malacatos',
        description: 'Completa la lección del parque La Tebaida.',
        kind: MissionKind.special,
        goal: const MissionGoal(
          eventType: ProgressEventType.lessonCompleted,
          count: 1,
          refId: 'leccion-malacatos-1',
        ),
        rewardPoints: 100,
        startsAt: monday,
        endsAt: monday.add(const Duration(days: 30)),
      ),
      Mission(
        id: 'mision-sopa-norte',
        title: 'Explorador del norte',
        description: 'Juega la sopa de letras del río Zamora.',
        kind: MissionKind.weekly,
        goal: const MissionGoal(
          eventType: ProgressEventType.gameCompleted,
          count: 1,
          refId: 'sopa-letras-norte',
        ),
        rewardPoints: 75,
        startsAt: monday,
        endsAt: monday.add(const Duration(days: 7)),
      ),
      // Vencida: no debe aparecer en getActiveMissions.
      Mission(
        id: 'mision-semana-pasada',
        title: 'Guardián de la semana pasada',
        description: 'Completa 2 lecciones.',
        kind: MissionKind.weekly,
        goal: const MissionGoal(
          eventType: ProgressEventType.lessonCompleted,
          count: 2,
        ),
        rewardPoints: 75,
        startsAt: monday.subtract(const Duration(days: 7)),
        endsAt: monday,
      ),
    ];
  }
}
