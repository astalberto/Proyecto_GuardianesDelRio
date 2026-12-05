import '../../domain/entities/player_progress.dart';
import '../../domain/events/progress_event.dart';

final class LevelRule {
  const LevelRule({
    required this.level,
    required this.name,
    required this.minPoints,
    this.description = '',
  });

  final int level;
  final String name;
  final int minPoints;
  final String description;
}

/// Tope diario de lo repetible (D9, ADR-0036): repetir un contenido de
/// [eventTypes] que ya se hizo otro día suma hasta [daily] Gotas XP por día.
final class RepeatCapRule {
  RepeatCapRule({
    required this.daily,
    required List<ProgressEventType> eventTypes,
  }) : eventTypes = List.unmodifiable(eventTypes);

  final int daily;
  final List<ProgressEventType> eventTypes;
}

final class BadgeRule {
  const BadgeRule({
    required this.id,
    required this.name,
    required this.description,
    required this.iconName,
    this.eventType,
    this.refId,
    this.count,
    this.pointsThreshold,
    this.level,
    this.comingSoon = false,
  });

  final String id;
  final String name;
  final String description;
  final String iconName;
  final ProgressEventType? eventType;
  final String? refId;
  final int? count;
  final int? pointsThreshold;

  /// Insignia de hito: se gana al llegar a este nivel (ADR-0036).
  final int? level;
  final bool comingSoon;
}

final class MissionRule {
  const MissionRule({
    required this.id,
    required this.cadence,
    required this.title,
    required this.description,
    required this.eventType,
    required this.count,
    required this.rewardPoints,
    this.refId,
  });

  final String id;
  final MissionCadence cadence;
  final String title;
  final String description;
  final ProgressEventType eventType;
  final String? refId;
  final int count;
  final int rewardPoints;
}

final class RankingSample {
  const RankingSample({required this.alias, required this.points});

  final String alias;
  final int points;
}

/// Valores **provisionales** de la economía de Gotas XP (decisión D6), leídos
/// de `assets/content/gamification.json`. Nunca se escriben en las pantallas.
final class ProgressRules {
  ProgressRules({
    required Map<ProgressEventType, int> pointsByEvent,
    required List<LevelRule> levels,
    required List<BadgeRule> badges,
    required List<MissionRule> missions,
    List<RankingSample> sampleRanking = const [],
    this.repeatCap,
  }) : pointsByEvent = Map.unmodifiable(pointsByEvent),
       levels = List.unmodifiable(levels),
       badges = List.unmodifiable(badges),
       missions = List.unmodifiable(missions),
       sampleRanking = List.unmodifiable(sampleRanking),
       assert(levels.isNotEmpty);

  factory ProgressRules.fromJson(Map<String, dynamic> json) => ProgressRules(
    pointsByEvent: {
      for (final MapEntry(:key, :value)
          in (json['points'] as Map<String, dynamic>).entries)
        ProgressEventType.fromWireName(key): value as int,
    },
    levels: [
      for (final level in (json['levels'] as List).cast<Map<String, dynamic>>())
        LevelRule(
          level: level['level'] as int,
          name: level['name'] as String,
          minPoints: level['minPoints'] as int,
          description: level['description'] as String? ?? '',
        ),
    ],
    repeatCap: switch (json['repeatCap']) {
      final Map<String, dynamic> cap => RepeatCapRule(
        daily: cap['daily'] as int,
        eventTypes: [
          for (final type in (cap['eventTypes'] as List).cast<String>())
            ProgressEventType.fromWireName(type),
        ],
      ),
      _ => null,
    },
    badges: [
      for (final badge in (json['badges'] as List).cast<Map<String, dynamic>>())
        _badgeFromJson(badge),
    ],
    missions: [
      for (final mission
          in (json['missions'] as List).cast<Map<String, dynamic>>())
        _missionFromJson(mission),
    ],
    sampleRanking: [
      for (final entry
          in (json['sampleRanking'] as List).cast<Map<String, dynamic>>())
        RankingSample(
          alias: entry['alias'] as String,
          points: entry['points'] as int,
        ),
    ],
  );

  final Map<ProgressEventType, int> pointsByEvent;
  final List<LevelRule> levels;
  final List<BadgeRule> badges;
  final List<MissionRule> missions;
  final List<RankingSample> sampleRanking;

  /// `null`: repetir siempre suma lo mismo.
  final RepeatCapRule? repeatCap;

  static BadgeRule _badgeFromJson(Map<String, dynamic> json) {
    final rule = json['rule'] as Map<String, dynamic>? ?? const {};
    final eventType = rule['eventType'] as String?;
    return BadgeRule(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
      iconName: json['icon'] as String,
      comingSoon: json['comingSoon'] == true,
      eventType: eventType == null
          ? null
          : ProgressEventType.fromWireName(eventType),
      refId: rule['refId'] as String?,
      count: rule['count'] as int?,
      pointsThreshold: rule['pointsThreshold'] as int?,
      level: rule['level'] as int?,
    );
  }

  static MissionRule _missionFromJson(Map<String, dynamic> json) {
    final goal = json['goal'] as Map<String, dynamic>;
    return MissionRule(
      id: json['id'] as String,
      cadence: switch (json['kind']) {
        'daily' => MissionCadence.daily,
        'weekly' => MissionCadence.weekly,
        _ => MissionCadence.special,
      },
      title: json['title'] as String,
      description: json['description'] as String,
      eventType: ProgressEventType.fromWireName(goal['eventType'] as String),
      refId: goal['refId'] as String?,
      count: goal['count'] as int,
      rewardPoints: json['rewardPoints'] as int,
    );
  }
}
