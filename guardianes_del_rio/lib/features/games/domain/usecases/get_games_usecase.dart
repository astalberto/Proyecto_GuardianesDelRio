import '../../../../core/domain/entities/zone.dart';
import '../entities/game.dart';
import '../repositories/game_repository.dart';

/// Juegos publicados; si se da [zone], solo los de esa zona.
final class GetGamesUseCase {
  const GetGamesUseCase(this._repository);

  final GameRepository _repository;

  Future<List<Game>> call({Zone? zone}) => _repository.getGames(zone: zone);
}
