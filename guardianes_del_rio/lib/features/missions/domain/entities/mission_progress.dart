import 'mission.dart';

/// Avance del usuario en sus misiones, tal como lo publica el backend
/// (solo lectura para el cliente).
final class MissionProgress {
  MissionProgress({
    Map<String, int> currentByMission = const {},
    Set<String> completedMissionIds = const {},
  }) : _currentByMission = Map.unmodifiable(currentByMission),
       _completedMissionIds = Set.unmodifiable(completedMissionIds);

  final Map<String, int> _currentByMission;
  final Set<String> _completedMissionIds;

  /// Eventos que ya cuentan para la meta, sin pasar de `goal.count`
  /// (para la etiqueta "1 / 3" de la barra de progreso).
  int currentFor(Mission mission) {
    if (isCompleted(mission)) return mission.goal.count;
    final current = _currentByMission[mission.id] ?? 0;
    return current.clamp(0, mission.goal.count);
  }

  /// Lo decide el backend (evento derivado `mission_completed`), no el conteo
  /// local.
  bool isCompleted(Mission mission) =>
      _completedMissionIds.contains(mission.id);
}
