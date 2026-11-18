import '../../../../core/domain/entities/zone.dart';
import '../entities/game.dart';

/// Contrato de minijuegos (API_CONTRACTS.md §2). Lectura directa de Firestore.
///
/// Lanza un `Failure` si algo falla; [getGame] lanza `NotFoundFailure` si el
/// juego no existe o no está publicado.
abstract interface class GameRepository {
  /// Juegos publicados; si se da [zone], solo los de esa zona.
  Future<List<Game>> getGames({Zone? zone});

  Future<Game> getGame(String gameId);
}
