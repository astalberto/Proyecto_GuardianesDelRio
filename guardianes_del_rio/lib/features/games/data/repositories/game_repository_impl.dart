import '../../../../core/data/content/content_source.dart';
import '../../../../core/domain/entities/zone.dart';
import '../../../../core/error/failure.dart';
import '../../domain/entities/game.dart';
import '../../domain/repositories/game_repository.dart';
import '../game_mappers.dart';

/// Juegos generados desde `firebase/seeds/games.json` (ADR-0015, ADR-0018).
/// [ContentSource] decide si salen de lo empaquetado o de Firestore
/// (ADR-0021).
final class GameRepositoryImpl implements GameRepository {
  GameRepositoryImpl(this._assets);

  final ContentSource _assets;
  Future<List<Game>>? _games;

  Future<List<Game>> _load() => _games ??= _read().catchError((Object error) {
    // Un fallo no se recuerda: "Intentar otra vez" vuelve a leer.
    _games = null;
    throw error is Failure ? error : const ServerFailure();
  });

  Future<List<Game>> _read() async => List.unmodifiable([
    for (final game in await _assets.load('games') as List)
      gameFromJson(game as Map<String, dynamic>),
  ]);

  @override
  Future<List<Game>> getGames({Zone? zone}) async => [
    for (final game in await _load())
      if (zone == null || game.zone == zone) game,
  ];

  @override
  Future<Game> getGame(String gameId) async {
    for (final game in await _load()) {
      if (game.id == gameId) return game;
    }
    throw NotFoundFailure('No existe el juego "$gameId"');
  }
}
