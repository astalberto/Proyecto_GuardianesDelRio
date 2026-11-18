import '../../../../core/domain/entities/zone.dart';
import '../entities/game.dart';

/// Contrato de juegos (API_CONTRACTS.md §2): cada [Game] es la página de una
/// zona, con sus actividades.
///
/// Lanza un `Failure` si algo falla; [getGame] lanza `NotFoundFailure` si el
/// juego no existe o no está publicado.
abstract interface class GameRepository {
  /// Juegos publicados; si se da [zone], solo los de esa zona.
  Future<List<Game>> getGames({Zone? zone});

  Future<Game> getGame(String gameId);
}
