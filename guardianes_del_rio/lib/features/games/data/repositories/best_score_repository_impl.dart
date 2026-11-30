import '../../../../core/domain/repositories/session_repository.dart';
import '../../../../core/error/failure.dart';
import '../../domain/repositories/best_score_repository.dart';
import '../datasources/best_score_local_source.dart';

/// Récords de la cuenta que tiene la sesión (ADR-0028).
final class BestScoreRepositoryImpl implements BestScoreRepository {
  const BestScoreRepositoryImpl(this._source, this._session);

  final BestScoreLocalSource _source;
  final SessionRepository _session;

  @override
  Future<int?> bestScore(String activityId) async =>
      _source.read(_session.currentUser.uid, activityId);

  @override
  Future<void> saveBestScore(String activityId, int score) async {
    try {
      await _source.write(_session.currentUser.uid, activityId, score);
    } on StateError {
      throw const ServerFailure('No pudimos guardar tu récord');
    }
  }
}
