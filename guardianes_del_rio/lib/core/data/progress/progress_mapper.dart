import '../../domain/entities/player_progress.dart';
import '../../domain/events/progress_event.dart';

/// `progress/{uid}` → [PlayerProgress]. El backend escribe el resumen con esta
/// forma (DATA_MODEL.md §5, ADR-0022); el campo `state` es suyo y se ignora.
/// `levels`, `repeats` y la descripción del nivel llegaron con ADR-0036: un
/// resumen anterior se lee sin ellos.
PlayerProgress playerProgressFromJson(Map<String, dynamic> json) {
  final level = json['level'] as Map<String, dynamic>;
  final repeats = json['repeats'] as Map<String, dynamic>?;
  return PlayerProgress(
    totalPoints: _int(json['totalPoints']),
    level: PlayerLevel(
      number: _int(level['number']),
      name: level['name'] as String,
      minPoints: _int(level['minPoints']),
      nextMinPoints: (level['nextMinPoints'] as num?)?.toInt(),
      description: level['description'] as String? ?? '',
    ),
    levels: [
      for (final tier
          in (json['levels'] as List? ?? const []).cast<Map<String, dynamic>>())
        LevelTier(
          number: _int(tier['number']),
          name: tier['name'] as String,
          minPoints: _int(tier['minPoints']),
          description: tier['description'] as String? ?? '',
        ),
    ],
    repeats: repeats == null
        ? null
        : RepeatAllowance(
            earnedToday: _int(repeats['earnedToday']),
            dailyCap: (repeats['dailyCap'] as num?)?.toInt(),
            eventTypes: [
              for (final type
                  in (repeats['eventTypes'] as List? ?? const [])
                      .cast<String>())
                ProgressEventType.fromWireName(type),
            ],
          ),
    streakDays: _int(json['streakDays']),
    lessonsCompleted: _int(json['lessonsCompleted']),
    quizzesCompleted: _int(json['quizzesCompleted']),
    gamesCompleted: _int(json['gamesCompleted']),
    missionsCompleted: _int(json['missionsCompleted']),
    badges: [
      for (final badge in (json['badges'] as List).cast<Map<String, dynamic>>())
        BadgeStatus(
          id: badge['id'] as String,
          name: badge['name'] as String,
          description: badge['description'] as String,
          iconName: badge['iconName'] as String,
          state: BadgeState.values.byName(badge['state'] as String),
          current: _int(badge['current']),
          target: _int(badge['target']),
        ),
    ],
    missions: [
      for (final mission
          in (json['missions'] as List).cast<Map<String, dynamic>>())
        MissionStatus(
          id: mission['id'] as String,
          ruleId: mission['ruleId'] as String,
          cadence: MissionCadence.values.byName(mission['cadence'] as String),
          title: mission['title'] as String,
          description: mission['description'] as String,
          eventType: ProgressEventType.fromWireName(
            mission['eventType'] as String,
          ),
          refId: mission['refId'] as String?,
          rewardPoints: _int(mission['rewardPoints']),
          current: _int(mission['current']),
          target: _int(mission['target']),
          completed: mission['completed'] as bool,
          // Con su desfase (hora de Ecuador): el mismo instante en cualquier zona.
          startsAt: DateTime.parse(mission['startsAt'] as String).toLocal(),
          endsAt: DateTime.parse(mission['endsAt'] as String).toLocal(),
        ),
    ],
  );
}

int _int(Object? value) => (value as num).toInt();
