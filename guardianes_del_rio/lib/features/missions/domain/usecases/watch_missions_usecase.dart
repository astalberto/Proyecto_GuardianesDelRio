import '../../../../core/domain/entities/player_progress.dart';
import '../../../../core/domain/repositories/progress_event_repository.dart';
import '../../../../core/domain/repositories/session_repository.dart';

/// Misiones vigentes con su avance, tal como las calcula el backend (en el
/// MVP, el simulado de ADR-0015). Emite de nuevo con cada evento.
final class WatchMissionsUseCase {
  const WatchMissionsUseCase(this._events, this._session);

  final ProgressEventRepository _events;
  final SessionRepository _session;

  Stream<List<MissionStatus>> call() => _events
      .watchProgress(_session.currentUser.uid)
      .map((progress) => sortMissions(progress.missions));
}

/// Primero el reto diario, luego las semanales y las especiales; dentro de
/// cada tipo, la que vence antes.
List<MissionStatus> sortMissions(Iterable<MissionStatus> missions) =>
    [...missions]..sort((a, b) {
      final byCadence = a.cadence.index.compareTo(b.cadence.index);
      if (byCadence != 0) return byCadence;
      final byEnd = a.endsAt.compareTo(b.endsAt);
      return byEnd != 0 ? byEnd : a.id.compareTo(b.id);
    });
