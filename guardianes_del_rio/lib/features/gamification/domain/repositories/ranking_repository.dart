import '../entities/ranking.dart';

/// Ranking del jugador (la parte `getRanking` de `GamificationRepository`,
/// API_CONTRACTS.md §2). Puntos e insignias ya llegan por el progreso de
/// `core/` (ADR-0015), así que aquí solo queda el ranking.
///
/// Lanza un `Failure` si algo falla.
abstract interface class RankingRepository {
  Future<Ranking> getRanking();
}
