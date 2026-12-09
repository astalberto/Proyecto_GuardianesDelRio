import 'package:guardianes_del_rio/core/data/progress/simulated_progress_repository.dart';
import 'package:guardianes_del_rio/core/domain/entities/player_progress.dart';
import 'package:guardianes_del_rio/core/domain/events/event_result.dart';
import 'package:guardianes_del_rio/core/domain/events/progress_event.dart';
import 'package:guardianes_del_rio/core/domain/repositories/progress_event_repository.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';

import 'fixtures.dart';

/// Progreso simulado en el que algunos tipos de evento responden como el
/// modo servidor en sus casos difíciles. Los demás suman como en el modo
/// local.
final class ScriptedProgress implements ProgressEventRepository {
  ScriptedProgress({this.rejects = const {}, this.statuses = const {}});

  /// Tipos que `POST /events` rechaza con un 422 (`ValidationFailure`):
  /// reintentar daría lo mismo.
  final Set<ProgressEventType> rejects;

  /// Tipos que vuelven con ese estado y sin Gotas XP: `pending` (sin
  /// internet) o `notCounted` (invitado).
  final Map<ProgressEventType, EventStatus> statuses;

  final _inner = SimulatedProgressRepository(
    loadRules: () async => mvpProgressRules(),
    store: InMemoryProgressStore(),
  );

  @override
  Future<EventResult> submit(ProgressEvent event) async {
    if (rejects.contains(event.type)) {
      throw const ValidationFailure('unknown_activity');
    }
    if (statuses[event.type] case final status?) {
      return EventResult(
        status: status,
        pointsAwarded: 0,
        totalPoints: 0,
        level: 1,
      );
    }
    return _inner.submit(event);
  }

  @override
  Stream<PlayerProgress> watchProgress(String uid) => _inner.watchProgress(uid);

  @override
  Future<void> sendPending(String uid) async {}

  @override
  int pendingCount(String uid) => 0;
}
