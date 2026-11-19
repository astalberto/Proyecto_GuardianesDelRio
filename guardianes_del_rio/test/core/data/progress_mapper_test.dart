import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/data/progress/progress_mapper.dart';
import 'package:guardianes_del_rio/core/domain/entities/player_progress.dart';
import 'package:guardianes_del_rio/core/domain/events/progress_event.dart';

/// `progress_summary_example.json` es lo que escribe el backend en
/// `progress/{uid}`; `backend/tests/test_points_engine.py` comprueba que lo
/// siga escribiendo así.
void main() {
  final example = jsonDecode(
    File('../firebase/seeds/app/progress_summary_example.json')
        .readAsStringSync(),
  ) as Map<String, dynamic>;

  test('lee progress/{uid} tal como lo escribe el backend', () {
    final progress = playerProgressFromJson(example);

    expect(progress.totalPoints, 35);
    expect(progress.level.number, 1);
    expect(progress.level.name, 'Arcilla');
    expect(progress.level.nextMinPoints, 50);
    expect(progress.streakDays, 1);
    expect(progress.quizzesCompleted, 1);
    expect(progress.missionsCompleted, 1);
    expect(
      {for (final badge in progress.badges) badge.id: badge.state},
      {
        'primera-trivia': BadgeState.unlocked,
        'guardian-a': BadgeState.unlocked,
        'dos-lecciones': BadgeState.locked,
        'cien-gotas': BadgeState.inProgress,
        'explorador': BadgeState.comingSoon,
      },
    );
    final cienGotas = progress.badges.firstWhere(
      (badge) => badge.id == 'cien-gotas',
    );
    expect((cienGotas.current, cienGotas.target), (35, 100));
  });

  test('las misiones conservan su vigencia en hora de Ecuador', () {
    final missions = {
      for (final mission in playerProgressFromJson(example).missions)
        mission.ruleId: mission,
    };

    final daily = missions['trivia-del-dia']!;
    expect(daily.id, 'trivia-del-dia_20261118');
    expect(daily.cadence, MissionCadence.daily);
    expect(daily.eventType, ProgressEventType.quizCompleted);
    expect(daily.completed, isTrue);
    expect(daily.startsAt.toUtc(), DateTime.utc(2026, 11, 18, 5));
    expect(daily.endsAt.toUtc(), DateTime.utc(2026, 11, 19, 5));
    expect(missions['tres-preguntas']!.cadence, MissionCadence.weekly);
    expect(missions['conoce-el-a']!.refId, 'leccion-a');
    expect(missions['conoce-el-a']!.completed, isFalse);
  });
}
