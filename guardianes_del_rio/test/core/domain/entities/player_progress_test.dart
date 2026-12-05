import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/entities/player_progress.dart';

const _ladder = [
  LevelTier(number: 1, name: 'Gota', minPoints: 0),
  LevelTier(number: 2, name: 'Vertiente', minPoints: 100),
  LevelTier(number: 3, name: 'Quebrada', minPoints: 250),
];

PlayerProgress _at(int points) {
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
    missions: const [],
  );
}

void main() {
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
}
