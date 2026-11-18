import '../../../../core/data/progress/progress_rules.dart';
import '../../../../core/domain/repositories/progress_event_repository.dart';
import '../../../../core/domain/repositories/session_repository.dart';
import '../../domain/entities/ranking.dart';
import '../../domain/repositories/ranking_repository.dart';

/// Ranking de muestra del MVP local (ADR-0015): los guardianes de ejemplo de
/// `gamification.json` y el jugador con sus Gotas XP reales. Con las cuentas
/// escolares (F0.3, F3.3) se reemplaza por `GET /rankings/{scope}`.
final class SampleRankingRepository implements RankingRepository {
  const SampleRankingRepository({
    required this._loadRules,
    required this._events,
    required this._session,
  });

  final Future<ProgressRules> Function() _loadRules;
  final ProgressEventRepository _events;
  final SessionRepository _session;

  @override
  Future<Ranking> getRanking() async {
    final rules = await _loadRules();
    final player = _session.currentUser;
    final progress = await _events.watchProgress(player.uid).first;
    return Ranking.rank([
      for (final sample in rules.sampleRanking)
        (alias: sample.alias, points: sample.points, isCurrentPlayer: false),
      (
        alias: player.alias,
        points: progress.totalPoints,
        isCurrentPlayer: true,
      ),
    ], isSample: true);
  }
}
