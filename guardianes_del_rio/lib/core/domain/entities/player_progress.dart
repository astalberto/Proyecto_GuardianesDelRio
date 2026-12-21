import 'dart:math' as math;

import '../events/progress_event.dart';

/// Nivel del jugador. La tabla es configuración del backend (decisión D6).
final class PlayerLevel {
  const PlayerLevel({
    required this.number,
    required this.name,
    required this.minPoints,
    this.nextMinPoints,
    this.description = '',
  });

  final int number;
  final String name;
  final int minPoints;

  /// `null` en el nivel más alto.
  final int? nextMinPoints;

  /// Qué significa llegar a este nivel (ADR-0036).
  final String description;
}

/// Un escalón de la escalera de niveles, tal como la publica el backend
/// (ADR-0036).
final class LevelTier {
  const LevelTier({
    required this.number,
    required this.name,
    required this.minPoints,
    this.description = '',
  });

  final int number;
  final String name;
  final int minPoints;
  final String description;
}

/// Dónde está un escalón respecto del nivel del jugador.
enum LevelTierState { reached, current, upcoming }

/// Tope diario de lo repetible (D9, ADR-0036): lo nuevo suma siempre, y
/// repetir [eventTypes] suma hasta [dailyCap] Gotas XP por día.
final class RepeatAllowance {
  RepeatAllowance({
    required this.earnedToday,
    this.dailyCap,
    List<ProgressEventType> eventTypes = const [],
  }) : eventTypes = List.unmodifiable(eventTypes);

  /// Gotas XP que sumaron hoy las repeticiones.
  final int earnedToday;

  /// `null` si no hay tope.
  final int? dailyCap;
  final List<ProgressEventType> eventTypes;

  /// Hoy las repeticiones ya no suman.
  bool get reached {
    final cap = dailyCap;
    return cap != null && earnedToday >= cap;
  }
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
    List<LevelTier> levels = const [],
    this.repeats,
  }) : badges = List.unmodifiable(badges),
       missions = List.unmodifiable(missions),
       levels = List.unmodifiable(levels);

  final int totalPoints;
  final PlayerLevel level;

  /// La escalera completa, en orden. Vacía si el backend todavía no la
  /// publica (un `progress/{uid}` anterior a ADR-0036).
  final List<LevelTier> levels;

  /// `null` si el backend todavía no lo publica.
  final RepeatAllowance? repeats;
  final int streakDays;
  final int lessonsCompleted;
  final int quizzesCompleted;
  final int gamesCompleted;
  final int missionsCompleted;
  final List<BadgeStatus> badges;
  final List<MissionStatus> missions;

  int get unlockedBadges => badges.where((badge) => badge.isUnlocked).length;

  /// Las [count] insignias que muestra Perfil (E-12): primero las que van en
  /// progreso, de la más cerca de lograrse a la más lejos, después las
  /// bloqueadas y al final las logradas, cada grupo en el orden del catálogo.
  /// Las que vienen "Próximamente" no se pueden ganar y no se muestran.
  List<BadgeStatus> nextBadges([int count = 3]) {
    int group(BadgeStatus badge) => switch (badge.state) {
      BadgeState.inProgress => 0,
      BadgeState.locked => 1,
      BadgeState.unlocked => 2,
      BadgeState.comingSoon => 3,
    };
    double done(BadgeStatus badge) =>
        badge.target <= 0 ? 0 : badge.current / badge.target;
    // Con el índice del catálogo, para que el orden no dependa de `sort`.
    final ordered =
        [
          for (final (index, badge) in badges.indexed)
            if (badge.state != BadgeState.comingSoon) (index, badge),
        ]..sort((a, b) {
          final byGroup = group(a.$2).compareTo(group(b.$2));
          if (byGroup != 0) return byGroup;
          final byDone = done(b.$2).compareTo(done(a.$2));
          return byDone != 0 ? byDone : a.$1.compareTo(b.$1);
        });
    return [for (final (_, badge) in ordered.take(count)) badge];
  }

  /// El nivel siguiente, o `null` en el más alto.
  LevelTier? get nextLevel {
    for (final tier in levels) {
      if (tier.number == level.number + 1) return tier;
    }
    return null;
  }

  /// Gotas XP que faltan para el nivel siguiente; `null` en el más alto.
  int? get pointsToNextLevel {
    final next = level.nextMinPoints;
    return next == null ? null : math.max(0, next - totalPoints);
  }

  /// Avance dentro del nivel actual, de 0 a 1 (1 en el más alto).
  double get levelProgress {
    final next = level.nextMinPoints;
    if (next == null || next <= level.minPoints) return 1;
    return ((totalPoints - level.minPoints) / (next - level.minPoints)).clamp(
      0.0,
      1.0,
    );
  }

  LevelTierState stateOf(LevelTier tier) => tier.number < level.number
      ? LevelTierState.reached
      : tier.number == level.number
      ? LevelTierState.current
      : LevelTierState.upcoming;

  /// Las misiones en curso; `null` si todavía no hay misiones.
  int? get openMissions => missions.isEmpty
      ? null
      : missions.where((mission) => !mission.completed).length;

  MissionStatus? get dailyMission {
    for (final mission in missions) {
      if (mission.cadence == MissionCadence.daily) return mission;
    }
    return null;
  }
}
