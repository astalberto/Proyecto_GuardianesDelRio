import '../../../../core/domain/events/event_result.dart';
import 'quiz.dart';

/// Lo que ganó el jugador en una partida (trivia o lección), sumando las
/// respuestas del backend a cada evento. No calcula puntos: solo junta lo que
/// el servidor ya decidió (regla 5).
final class RewardSummary {
  const RewardSummary._({
    required this.pointsBefore,
    required this.pointsAfter,
    required this.newBadgeIds,
    required this.completedMissionIds,
  });

  const RewardSummary.empty()
    : pointsBefore = null,
      pointsAfter = null,
      newBadgeIds = const [],
      completedMissionIds = const [];

  /// Saldo antes del primer evento; `null` si todavía no hubo ninguno.
  final int? pointsBefore;
  final int? pointsAfter;
  final List<String> newBadgeIds;
  final List<String> completedMissionIds;

  /// Gotas XP ganadas en esta partida (0 si todo era repetido).
  int get earned => (pointsAfter ?? 0) - (pointsBefore ?? 0);

  RewardSummary addEvent(EventResult result) => _add(
    pointsAwarded: result.pointsAwarded,
    totalPoints: result.totalPoints,
    newBadgeIds: result.newBadgeIds,
    completedMissionIds: result.completedMissionIds,
  );

  RewardSummary addQuiz(QuizResult result) => _add(
    pointsAwarded: result.pointsAwarded,
    totalPoints: result.totalPoints,
    newBadgeIds: result.newBadgeIds,
    completedMissionIds: result.completedMissionIds,
  );

  RewardSummary _add({
    required int pointsAwarded,
    required int totalPoints,
    required List<String> newBadgeIds,
    required List<String> completedMissionIds,
  }) => RewardSummary._(
    pointsBefore: pointsBefore ?? totalPoints - pointsAwarded,
    pointsAfter: totalPoints,
    newBadgeIds: _merge(this.newBadgeIds, newBadgeIds),
    completedMissionIds: _merge(this.completedMissionIds, completedMissionIds),
  );

  static List<String> _merge(List<String> a, List<String> b) =>
      List.unmodifiable({...a, ...b});
}
