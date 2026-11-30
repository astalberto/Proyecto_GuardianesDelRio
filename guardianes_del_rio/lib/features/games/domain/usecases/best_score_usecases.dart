import '../repositories/best_score_repository.dart';

/// Lo que dejó una partida contra reloj: el récord y si se acaba de batir.
final class BestScoreResult {
  const BestScoreResult({required this.best, required this.isNewRecord});

  final int best;
  final bool isNewRecord;
}

final class GetBestScoreUseCase {
  const GetBestScoreUseCase(this._scores);

  final BestScoreRepository _scores;

  Future<int?> call(String activityId) => _scores.bestScore(activityId);
}

/// Guarda [score] si supera el récord. Una partida en cero no es récord.
final class RecordScoreUseCase {
  const RecordScoreUseCase(this._scores);

  final BestScoreRepository _scores;

  Future<BestScoreResult> call(String activityId, int score) async {
    final previous = await _scores.bestScore(activityId);
    if (score <= 0 || (previous != null && previous >= score)) {
      return BestScoreResult(best: previous ?? 0, isNewRecord: false);
    }
    await _scores.saveBestScore(activityId, score);
    return BestScoreResult(best: score, isNewRecord: true);
  }
}
