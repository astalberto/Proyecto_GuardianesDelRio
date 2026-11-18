import '../events/progress_event.dart';

/// Nivel del jugador. La tabla es configuración del backend (decisión D6).
final class PlayerLevel {
  const PlayerLevel({
    required this.number,
    required this.name,
    required this.minPoints,
    this.nextMinPoints,
  });

  final int number;
  final String name;
  final int minPoints;

  /// `null` en el nivel más alto.
  final int? nextMinPoints;
}

enum BadgeState { unlocked, inProgress, locked, comingSoon }

/// Insignia del catálogo con su avance para este jugador.
final class BadgeStatus {
  const BadgeStatus({
    required this.id,
    required this.name,
    required this.description,
    required this.iconName,
    required this.state,
    required this.current,
    required this.target,
  });

  final String id;
  final String name;
  final String description;
  final String iconName;
  final BadgeState state;
  final int current;
  final int target;

  bool get isUnlocked => state == BadgeState.unlocked;
}

enum MissionCadence { daily, weekly, special }

/// Misión vigente con su avance, tal como lo calcula el backend.
final class MissionStatus {
  const MissionStatus({
    required this.id,
    required this.ruleId,
    required this.cadence,
    required this.title,
    required this.description,
    required this.eventType,
    required this.rewardPoints,
    required this.current,
    required this.target,
    required this.completed,
    required this.startsAt,
    required this.endsAt,
    this.refId,
  });

  /// Identificador de esta vigencia (por ejemplo, la del día).
  final String id;
  final String ruleId;
  final MissionCadence cadence;
  final String title;
  final String description;
  final ProgressEventType eventType;
  final String? refId;
  final int rewardPoints;
  final int current;
  final int target;
  final bool completed;
  final DateTime startsAt;
  final DateTime endsAt;
}

/// Resumen del progreso del jugador. **Solo lo escribe el backend** (regla 5):
/// el cliente lo observa y nunca lo modifica.
final class PlayerProgress {
  PlayerProgress({
    required this.totalPoints,
    required this.level,
    required this.streakDays,
    required this.lessonsCompleted,
    required this.quizzesCompleted,
    required this.gamesCompleted,
    required this.missionsCompleted,
    required List<BadgeStatus> badges,
    required List<MissionStatus> missions,
  }) : badges = List.unmodifiable(badges),
       missions = List.unmodifiable(missions);

  final int totalPoints;
  final PlayerLevel level;
  final int streakDays;
  final int lessonsCompleted;
  final int quizzesCompleted;
  final int gamesCompleted;
  final int missionsCompleted;
  final List<BadgeStatus> badges;
  final List<MissionStatus> missions;

  int get unlockedBadges => badges.where((badge) => badge.isUnlocked).length;

  MissionStatus? get dailyMission {
    for (final mission in missions) {
      if (mission.cadence == MissionCadence.daily) return mission;
    }
    return null;
  }
}
