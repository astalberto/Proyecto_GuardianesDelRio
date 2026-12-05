import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/data/progress/progress_rules.dart';
import 'package:guardianes_del_rio/core/data/progress/simulated_progress_repository.dart';
import 'package:guardianes_del_rio/core/domain/entities/player_progress.dart';
import 'package:guardianes_del_rio/core/domain/events/event_result.dart';
import 'package:guardianes_del_rio/core/domain/events/progress_event.dart';

/// Paridad del motor de la app (modo local) con el del backend (decisiones D5
/// y D12).
///
/// Corre `firebase/seeds/app/progress_cases.json`, el mismo archivo que corre
/// `backend/tests/test_points_parity.py`: si un motor cambia solo, una de las
/// dos pruebas falla. Las horas del archivo son locales (las del teléfono).
void main() {
  final fixture = jsonDecode(
    File('../firebase/seeds/app/progress_cases.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final rules = fixture['rules'] as Map<String, dynamic>;
  final cases = (fixture['cases'] as List).cast<Map<String, dynamic>>();
  final invalidIds = (fixture['invalidIds'] as List)
      .cast<Map<String, dynamic>>();

  group('casos compartidos con el backend', () {
    for (final testCase in cases) {
      test(testCase['name'] as String, () async {
        var now = DateTime(2000);
        final repository = SimulatedProgressRepository(
          loadRules: () async => ProgressRules.fromJson(rules),
          store: InMemoryProgressStore(),
          clock: () => now,
        );
        addTearDown(repository.dispose);
        final uid = testCase['uid'] as String;

        for (final (kind, item) in _timeline(testCase)) {
          now = DateTime.parse(item['at'] as String);
          final where = '${testCase['name']} @ ${item['at']}';
          if (kind == _Kind.step) {
            final event = ProgressEvent.create(
              uid: uid,
              type: ProgressEventType.fromWireName(item['type'] as String),
              refId: item['refId'] as String,
              payload: (item['payload'] as Map<String, dynamic>?) ?? const {},
              clientCreatedAt: now,
            );
            expect(event.id, item['id'], reason: '$where: ID del evento');
            final result = await repository.submit(event);
            if (item['result'] case final Map<String, dynamic> expected) {
              _expectMatches(_resultView(result), expected, where);
            }
          } else {
            final progress = await repository.watchProgress(uid).first;
            _expectMatches(
              _progressView(progress),
              item['expect'] as Map<String, dynamic>,
              where,
            );
          }
        }
      });
    }
  });

  group('la app nunca arma los IDs que el backend rechaza', () {
    for (final bad in invalidIds) {
      test(bad['why'] as String, () {
        final event = ProgressEvent.create(
          uid: bad['uid'] as String,
          type: ProgressEventType.fromWireName(bad['type'] as String),
          refId: bad['refId'] as String,
          payload: (bad['payload'] as Map<String, dynamic>?) ?? const {},
          clientCreatedAt: DateTime.parse(bad['at'] as String),
        );

        expect(event.id, isNot(bad['id']));
      });
    }
  });
}

enum _Kind { step, check }

/// Pasos y comprobaciones en orden de hora; a la misma hora, primero el paso.
List<(_Kind, Map<String, dynamic>)> _timeline(Map<String, dynamic> testCase) {
  final items = [
    for (final step in (testCase['steps'] as List).cast<Map<String, dynamic>>())
      (_Kind.step, step),
    for (final check
        in (testCase['checks'] as List).cast<Map<String, dynamic>>())
      (_Kind.check, check),
  ];
  final order = {for (final (index, item) in items.indexed) item: index};
  return items..sort((a, b) {
    final byTime = (a.$2['at'] as String).compareTo(b.$2['at'] as String);
    if (byTime != 0) return byTime;
    final byKind = a.$1.index.compareTo(b.$1.index);
    return byKind != 0 ? byKind : order[a]!.compareTo(order[b]!);
  });
}

Map<String, Object?> _progressView(PlayerProgress progress) => {
  'totalPoints': progress.totalPoints,
  'level': progress.level.number,
  'nextMinPoints': progress.level.nextMinPoints,
  'streakDays': progress.streakDays,
  'lessonsCompleted': progress.lessonsCompleted,
  'quizzesCompleted': progress.quizzesCompleted,
  'gamesCompleted': progress.gamesCompleted,
  'missionsCompleted': progress.missionsCompleted,
  'repeats': {
    'earnedToday': progress.repeats?.earnedToday,
    'dailyCap': progress.repeats?.dailyCap,
  },
  'badges': {for (final badge in progress.badges) badge.id: badge.state.name},
  'missions': {
    for (final mission in progress.missions)
      mission.ruleId: {
        'id': mission.id,
        'current': mission.current,
        'completed': mission.completed,
      },
  },
};

Map<String, Object?> _resultView(EventResult result) => {
  'status': result.status.name,
  'pointsAwarded': result.pointsAwarded,
  'totalPoints': result.totalPoints,
  'level': result.level,
  'newBadgeIds': result.newBadgeIds,
  'completedMissionIds': result.completedMissionIds,
};

/// Compara solo lo que el caso pide (las expectativas son parciales).
void _expectMatches(
  Map<String, Object?> actual,
  Map<String, dynamic> expected,
  String where,
) {
  for (final MapEntry(:key, :value) in expected.entries) {
    expect(actual.containsKey(key), isTrue, reason: '$where: falta $key');
    if (value is Map<String, dynamic>) {
      _expectMatches(
        actual[key]! as Map<String, Object?>,
        value,
        '$where.$key',
      );
    } else {
      expect(actual[key], value, reason: '$where.$key');
    }
  }
}
