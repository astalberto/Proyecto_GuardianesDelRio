import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/entities/player_progress.dart';
import 'package:guardianes_del_rio/core/domain/events/progress_event.dart';

const _ladder = [
  LevelTier(number: 1, name: 'Gota', minPoints: 0),
  LevelTier(number: 2, name: 'Vertiente', minPoints: 100),
  LevelTier(number: 3, name: 'Quebrada', minPoints: 250),
];

PlayerProgress _at(int points, {List<MissionStatus> missions = const []}) {
  final index = _ladder.lastIndexWhere((tier) => points >= tier.minPoints);
  final tier = _ladder[index];
  return PlayerProgress(
    totalPoints: points,
    level: PlayerLevel(
      number: tier.number,
      name: tier.name,
      minPoints: tier.minPoints,
      nextMinPoints: index + 1 < _ladder.length
          ? _ladder[index + 1].minPoints
          : null,
    ),
    levels: _ladder,
    streakDays: 0,
    lessonsCompleted: 0,
    quizzesCompleted: 0,
    gamesCompleted: 0,
    missionsCompleted: 0,
    badges: const [],
    missions: missions,
  );
}

MissionStatus _mission(String id, {required bool completed}) => MissionStatus(
  id: id,
  ruleId: id,
  cadence: MissionCadence.weekly,
  title: id,
  description: id,
  eventType: ProgressEventType.lessonCompleted,
  rewardPoints: 10,
  current: completed ? 1 : 0,
  target: 1,
  completed: completed,
  startsAt: DateTime(2026, 12, 1),
  endsAt: DateTime(2026, 12, 8),
);

void main() {
  test('las misiones en curso; sin misiones, ninguna cifra', () {
    expect(_at(0).openMissions, isNull, reason: 'no "Todas cumplidas"');
    expect(
      _at(
        0,
        missions: [
          _mission('a', completed: true),
          _mission('b', completed: false),
        ],
      ).openMissions,
      1,
    );
    expect(_at(0, missions: [_mission('a', completed: true)]).openMissions, 0);
  });

  test('el siguiente nivel, lo que falta y el avance dentro del nivel', () {
    final progress = _at(175);

    expect(progress.nextLevel?.name, 'Quebrada');
    expect(progress.pointsToNextLevel, 75);
    expect(progress.levelProgress, 0.5);
    expect(
      [for (final tier in _ladder) progress.stateOf(tier)],
      [LevelTierState.reached, LevelTierState.current, LevelTierState.upcoming],
    );
  });

  test('en el nivel más alto no hay siguiente y la barra está llena', () {
    final progress = _at(900);

    expect(progress.nextLevel, isNull);
    expect(progress.pointsToNextLevel, isNull);
    expect(progress.levelProgress, 1);
  });

  test('el tope de lo repetible se alcanza al llegar a la cifra', () {
    expect(RepeatAllowance(earnedToday: 99, dailyCap: 100).reached, isFalse);
    expect(RepeatAllowance(earnedToday: 100, dailyCap: 100).reached, isTrue);
    expect(RepeatAllowance(earnedToday: 500).reached, isFalse);
  });

  group('las insignias de Perfil', () {
    BadgeStatus badge(String id, BadgeState state, [int current = 0]) =>
        BadgeStatus(
          id: id,
          name: id,
          description: id,
          iconName: 'trophy',
          state: state,
          current: current,
          target: 4,
        );

    PlayerProgress withBadges(List<BadgeStatus> badges) => PlayerProgress(
      totalPoints: 0,
      level: const PlayerLevel(number: 1, name: 'Gota', minPoints: 0),
      streakDays: 0,
      lessonsCompleted: 0,
      quizzesCompleted: 0,
      gamesCompleted: 0,
      missionsCompleted: 0,
      badges: badges,
      missions: const [],
    );

    test('primero la más cerca de lograrse, después las bloqueadas', () {
      final progress = withBadges([
        badge('lograda', BadgeState.unlocked, 4),
        badge('bloqueada', BadgeState.locked),
        badge('pronto', BadgeState.comingSoon),
        badge('a-medias', BadgeState.inProgress, 2),
        badge('casi', BadgeState.inProgress, 3),
      ]);

      expect(
        [for (final b in progress.nextBadges()) b.id],
        ['casi', 'a-medias', 'bloqueada'],
      );
    });

    test('con todas logradas muestra las logradas, nunca las de pronto', () {
      final progress = withBadges([
        badge('pronto', BadgeState.comingSoon),
        badge('una', BadgeState.unlocked, 4),
        badge('otra', BadgeState.unlocked, 4),
      ]);

      expect([for (final b in progress.nextBadges()) b.id], ['una', 'otra']);
    });
  });
}
