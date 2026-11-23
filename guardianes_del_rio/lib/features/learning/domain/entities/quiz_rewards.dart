import '../../../../core/domain/events/reward_summary.dart';
import 'quiz.dart';

/// Suma el resultado de una trivia al resumen de la partida.
extension QuizRewards on RewardSummary {
  RewardSummary addQuiz(QuizResult result) => add(
    pointsAwarded: result.pointsAwarded,
    totalPoints: result.totalPoints,
    newBadgeIds: result.newBadgeIds,
    completedMissionIds: result.completedMissionIds,
  );
}
