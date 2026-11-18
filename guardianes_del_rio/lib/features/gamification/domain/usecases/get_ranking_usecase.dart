import '../entities/ranking.dart';
import '../repositories/ranking_repository.dart';

final class GetRankingUseCase {
  const GetRankingUseCase(this._rankings);

  final RankingRepository _rankings;

  Future<Ranking> call() => _rankings.getRanking();
}
