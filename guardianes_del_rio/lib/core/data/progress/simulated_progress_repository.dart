import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/player_progress.dart';
import '../../domain/events/event_result.dart';
import '../../domain/events/progress_event.dart';
import '../../domain/repositories/progress_event_repository.dart';
import '../../error/failure.dart';
import 'progress_rules.dart';

/// Dónde guarda su estado el backend simulado.
abstract interface class ProgressStore {
  Future<String?> read();

  Future<void> write(String value);
}

final class PreferencesProgressStore implements ProgressStore {
  const PreferencesProgressStore(this._preferences);

  static const _key = 'simulated_progress_v1';

  final SharedPreferences _preferences;

  @override
  Future<String?> read() async => _preferences.getString(_key);

  @override
  Future<void> write(String value) => _preferences.setString(_key, value);
}

final class InMemoryProgressStore implements ProgressStore {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String value) async => this.value = value;
}

/// Sustituto local del backend de eventos (ADR-0015), hasta que exista
/// `POST /events`.
///
/// Se comporta como el contrato de API_CONTRACTS.md §3.4: la idempotencia
/// descansa en el ID del evento y los puntos, niveles, misiones e insignias se
/// derivan aquí, con las reglas de `gamification.json`. Las pantallas no
/// calculan nada (regla 5). El progreso vive solo en este dispositivo.
final class SimulatedProgressRepository implements ProgressEventRepository {
  SimulatedProgressRepository({
    required this._loadRules,
    required this._store,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final Future<ProgressRules> Function() _loadRules;
  final ProgressStore _store;
  final DateTime Function() _clock;
  final StreamController<void> _changes = StreamController<void>.broadcast();

  Future<_Ledger>? _ledger;

  Future<_Ledger> _ready() => _ledger ??= _open().catchError((Object error) {
    _ledger = null;
    throw error is Failure ? error : const ServerFailure();
  });

  Future<_Ledger> _open() async {
    final rules = await _loadRules();
    final stored = await _store.read();
    final events = stored == null
        ? <_RecordedEvent>[]
        : [
            for (final item in jsonDecode(stored) as List)
              _RecordedEvent.fromJson(item as Map<String, dynamic>),
          ];
    return _Ledger(rules, events);
  }

  @override
  Future<EventResult> submit(ProgressEvent event) async {
    final ledger = await _ready();
    final now = _clock();
    final before = ledger.snapshot(now);
    if (ledger.contains(event.id)) {
      return EventResult(
        status: EventStatus.duplicate,
        pointsAwarded: 0,
        totalPoints: before.totalPoints,
        level: before.level.number,
      );
    }

    final day = _dayKey(now);
    final eventPoints = ledger.pointsFor(event.type, event.refId, day);
    ledger.add(
      _RecordedEvent(
        id: event.id,
        type: event.type,
        refId: event.refId,
        day: day,
        points: eventPoints,
      ),
    );

    var missionPoints = 0;
    final completedMissions = <String>[];
    for (final mission in ledger.snapshot(now).missions) {
      final wasDone = before.missions.any(
        (previous) => previous.id == mission.id && previous.completed,
      );
      if (wasDone || mission.current < mission.target) continue;
      missionPoints += mission.rewardPoints;
      completedMissions.add(mission.id);
      ledger.add(
        _RecordedEvent(
          id: '${event.uid}_${mission.id}_mission_completed',
          type: ProgressEventType.missionCompleted,
          refId: mission.id,
          day: day,
          points: mission.rewardPoints,
        ),
      );
    }

    final after = ledger.snapshot(now);
    await _store.write(jsonEncode(ledger.toJson()));
    _changes.add(null);

    final unlockedBefore = {
      for (final badge in before.badges)
        if (badge.isUnlocked) badge.id,
    };
    return EventResult(
      status: EventStatus.processed,
      pointsAwarded: eventPoints + missionPoints,
      totalPoints: after.totalPoints,
      level: after.level.number,
      newBadgeIds: [
        for (final badge in after.badges)
          if (badge.isUnlocked && !unlockedBefore.contains(badge.id)) badge.id,
      ],
      completedMissionIds: completedMissions,
    );
  }

  @override
  Stream<PlayerProgress> watchProgress(String uid) async* {
    final ledger = await _ready();
    yield ledger.snapshot(_clock());
    await for (final _ in _changes.stream) {
      yield ledger.snapshot(_clock());
    }
  }

  /// En el modo local todo se procesa al momento: nunca queda nada pendiente.
  @override
  Future<void> sendPending(String uid) async {}

  @override
  int pendingCount(String uid) => 0;

  void dispose() => _changes.close();
}

/// Progreso de alguien sin eventos, con las reglas locales. El modo servidor lo
/// muestra mientras el backend no escribió `progress/{uid}` (decisión D11); el
/// caso «sin eventos» de `progress_cases.json` prueba que coincide con el del
/// servidor.
PlayerProgress emptyProgress(ProgressRules rules, DateTime now) =>
    _Ledger(rules, []).snapshot(now);

String _dayKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}'
    '${date.month.toString().padLeft(2, '0')}'
    '${date.day.toString().padLeft(2, '0')}';

DateTime _dayFromKey(String key) => DateTime(
  int.parse(key.substring(0, 4)),
  int.parse(key.substring(4, 6)),
  int.parse(key.substring(6, 8)),
);

final class _RecordedEvent {
  const _RecordedEvent({
    required this.id,
    required this.type,
    required this.refId,
    required this.day,
    required this.points,
  });

  factory _RecordedEvent.fromJson(Map<String, dynamic> json) => _RecordedEvent(
    id: json['id'] as String,
    type: ProgressEventType.fromWireName(json['type'] as String),
    refId: json['refId'] as String,
    day: json['day'] as String,
    points: json['points'] as int,
  );

  final String id;
  final ProgressEventType type;
  final String refId;

  /// `yyyymmdd`, hora local.
  final String day;
  final int points;

  Map<String, Object> toJson() => {
    'id': id,
    'type': type.wireName,
    'refId': refId,
    'day': day,
    'points': points,
  };
}

/// Libro de eventos procesados: todo el progreso se deriva de él.
final class _Ledger {
  _Ledger(this.rules, List<_RecordedEvent> events)
    : _events = events,
      _ids = {for (final event in events) event.id};

  final ProgressRules rules;
  final List<_RecordedEvent> _events;
  final Set<String> _ids;

  bool contains(String id) => _ids.contains(id);

  void add(_RecordedEvent event) {
    _events.add(event);
    _ids.add(event.id);
  }

  List<Map<String, Object>> toJson() => [
    for (final event in _events) event.toJson(),
  ];

  Iterable<_RecordedEvent> _ofType(ProgressEventType type, {String? refId}) =>
      _events.where(
        (event) =>
            event.type == type && (refId == null || event.refId == refId),
      );

  /// Gotas XP del evento: lo nuevo suma siempre; repetir un contenido que ya
  /// se hizo otro día suma hasta el tope del día (ADR-0036). Las recompensas
  /// de misión no cuentan para el tope.
  int pointsFor(ProgressEventType type, String refId, String day) {
    final points = rules.pointsByEvent[type] ?? 0;
    final cap = rules.repeatCap;
    if (cap == null ||
        !cap.eventTypes.contains(type) ||
        _ofType(type, refId: refId).isEmpty) {
      return points;
    }
    return math.max(0, math.min(points, cap.daily - _repeatPointsOn(day)));
  }

  /// Lo que sumaron las repeticiones el día [day].
  int _repeatPointsOn(String day) {
    final cap = rules.repeatCap;
    if (cap == null) return 0;
    final seen = <(ProgressEventType, String)>{};
    var points = 0;
    for (final event in _events) {
      final repeated = !seen.add((event.type, event.refId));
      if (repeated && event.day == day && cap.eventTypes.contains(event.type)) {
        points += event.points;
      }
    }
    return points;
  }

  List<LevelRule> get _levels =>
      [...rules.levels]..sort((a, b) => a.minPoints.compareTo(b.minPoints));

  PlayerProgress snapshot(DateTime now) {
    final total = _events.fold<int>(0, (sum, event) => sum + event.points);
    final cap = rules.repeatCap;
    return PlayerProgress(
      totalPoints: total,
      level: _levelFor(total),
      levels: [
        for (final level in _levels)
          LevelTier(
            number: level.level,
            name: level.name,
            minPoints: level.minPoints,
            description: level.description,
          ),
      ],
      repeats: RepeatAllowance(
        earnedToday: _repeatPointsOn(_dayKey(now)),
        dailyCap: cap?.daily,
        eventTypes: cap?.eventTypes ?? const [],
      ),
      streakDays: _streak(now),
      lessonsCompleted: _distinctRefs(ProgressEventType.lessonCompleted),
      quizzesCompleted: _ofType(ProgressEventType.quizCompleted).length,
      gamesCompleted: _ofType(ProgressEventType.gameCompleted).length,
      missionsCompleted: _ofType(ProgressEventType.missionCompleted).length,
      badges: [for (final rule in rules.badges) _badge(rule, total)],
      missions: [for (final rule in rules.missions) _mission(rule, now)],
    );
  }

  int _distinctRefs(ProgressEventType type, {String? refId}) =>
      {for (final event in _ofType(type, refId: refId)) event.refId}.length;

  PlayerLevel _levelFor(int points) {
    final levels = _levels;
    var index = 0;
    for (var i = 0; i < levels.length; i++) {
      if (points >= levels[i].minPoints) index = i;
    }
    final level = levels[index];
    return PlayerLevel(
      number: level.level,
      name: level.name,
      minPoints: level.minPoints,
      nextMinPoints: index + 1 < levels.length
          ? levels[index + 1].minPoints
          : null,
      description: level.description,
    );
  }

  /// Días seguidos con actividad, contando hasta hoy o ayer: perder la racha
  /// no quita nada de lo ganado (plan §2.1).
  int _streak(DateTime now) {
    final days = {for (final event in _events) event.day};
    var cursor = DateTime(now.year, now.month, now.day);
    if (!days.contains(_dayKey(cursor))) {
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }
    var streak = 0;
    while (days.contains(_dayKey(cursor))) {
      streak++;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }
    return streak;
  }

  BadgeStatus _badge(BadgeRule rule, int totalPoints) {
    final (current, target) = switch (rule) {
      BadgeRule(comingSoon: true) => (0, 1),
      BadgeRule(:final pointsThreshold?) => (totalPoints, pointsThreshold),
      BadgeRule(:final level?) => (_levelFor(totalPoints).number, level),
      BadgeRule(:final eventType?) => (
        _distinctRefs(eventType, refId: rule.refId),
        rule.count ?? 1,
      ),
      _ => (0, 1),
    };
    final state = rule.comingSoon
        ? BadgeState.comingSoon
        : current >= target
        ? BadgeState.unlocked
        : current > 0
        ? BadgeState.inProgress
        : BadgeState.locked;
    return BadgeStatus(
      id: rule.id,
      name: rule.name,
      description: rule.description,
      iconName: rule.iconName,
      state: state,
      current: current.clamp(0, target),
      target: target,
    );
  }

  MissionStatus _mission(MissionRule rule, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final (start, end, instanceId) = switch (rule.cadence) {
      MissionCadence.daily => (
        today,
        DateTime(today.year, today.month, today.day + 1),
        '${rule.id}_${_dayKey(today)}',
      ),
      MissionCadence.weekly => () {
        final monday = DateTime(
          today.year,
          today.month,
          today.day - (today.weekday - 1),
        );
        return (
          monday,
          DateTime(monday.year, monday.month, monday.day + 7),
          '${rule.id}_${_dayKey(monday)}',
        );
      }(),
      MissionCadence.special => (
        DateTime(today.year, today.month, 1),
        DateTime(today.year, today.month + 2, 1),
        rule.id,
      ),
    };
    final inWindow = _ofType(rule.eventType, refId: rule.refId).where((event) {
      if (rule.cadence == MissionCadence.special) return true;
      final day = _dayFromKey(event.day);
      return !day.isBefore(start) && day.isBefore(end);
    });
    return MissionStatus(
      id: instanceId,
      ruleId: rule.id,
      cadence: rule.cadence,
      title: rule.title,
      description: rule.description,
      eventType: rule.eventType,
      refId: rule.refId,
      rewardPoints: rule.rewardPoints,
      current: inWindow.length.clamp(0, rule.count),
      target: rule.count,
      completed: _ids.any(
        (id) => id.endsWith('_${instanceId}_mission_completed'),
      ),
      startsAt: start,
      endsAt: end,
    );
  }
}
