/// Récord personal de un reto contra reloj (ADR-0028). Vive en el teléfono y
/// por cuenta: nunca va al backend ni da Gotas XP, que solo calcula el
/// servidor (regla 5).
abstract interface class BestScoreRepository {
  /// El récord de [activityId] de la cuenta actual; `null` si todavía no hay.
  Future<int?> bestScore(String activityId);

  Future<void> saveBestScore(String activityId, int score);
}
