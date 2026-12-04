import '../../../../core/domain/events/event_result.dart';
import '../../../../core/domain/events/progress_event.dart';
import '../../../../core/domain/repositories/progress_event_repository.dart';
import '../../../../core/domain/repositories/session_repository.dart';
import '../../../../core/error/failure.dart';
import '../entities/game.dart';
import '../repositories/game_repository.dart';

/// Una actividad con la página a la que pertenece (su zona y su frase de
/// cierre).
final class GameActivityContent {
  const GameActivityContent({required this.game, required this.activity});

  final Game game;
  final GameActivity activity;
}

/// Carga una actividad por su ID (`A5-wordsearch`).
///
/// Lanza `NotFoundFailure` si no existe o si no se puede jugar (sin datos,
/// sensible o deshabilitada por un admin).
final class GetGameActivityUseCase {
  const GetGameActivityUseCase(this._games);

  final GameRepository _games;

  Future<GameActivityContent> call(String activityId) async {
    final game = await _games.getGame(Game.idOfActivity(activityId));
    final activity = game.activity(activityId);
    if (activity == null || !activity.isPlayable || !activity.showsInHub) {
      throw NotFoundFailure('No existe el juego "$activityId"');
    }
    return GameActivityContent(game: game, activity: activity);
  }
}

/// Registra que se terminó una actividad (`game_completed`, ADR-0017). El
/// cliente solo cuenta el hecho: cuántas Gotas XP vale lo decide el backend, y
/// repetirla el mismo día no vuelve a sumar (ID diario).
final class CompleteGameActivityUseCase {
  CompleteGameActivityUseCase(
    this._events,
    this._session, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final ProgressEventRepository _events;
  final SessionRepository _session;
  final DateTime Function() _clock;

  Future<EventResult> call(GameActivityContent content) => _events.submit(
    ProgressEvent.gameActivityCompleted(
      uid: _session.currentUser.uid,
      gameId: content.game.id,
      activityId: content.activity.id,
      clientCreatedAt: _clock(),
    ),
  );
}
