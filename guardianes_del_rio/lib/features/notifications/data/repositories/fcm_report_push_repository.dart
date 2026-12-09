import '../../../../core/data/api/account_api.dart';
import '../../domain/repositories/report_push_repository.dart';
import '../datasources/fcm_topic_datasource.dart';
import '../datasources/push_preferences_source.dart';

/// El tema de la cuenta sale de `POST /me` (idempotente) y el teléfono lo
/// recuerda, con su `uid`, para no pedirlo en cada inicio y para poder
/// desuscribirse al salir: FCM no deja preguntar a qué temas está suscrito.
final class FcmReportPushRepository implements ReportPushRepository {
  const FcmReportPushRepository(this._fcm, this._api, this._saved);

  final FcmTopicDataSource _fcm;
  final AccountApi _api;
  final PushPreferencesSource _saved;

  @override
  Future<void> follow(String uid) async {
    if (_saved.reportUid == uid) return;
    await unfollow();
    final topic = (await _api.ensure())['pushTopic'];
    if (topic is! String || topic.isEmpty) return;
    await _fcm.subscribe(topic);
    await _saved.setReportFollow(uid, topic);
  }

  @override
  Future<void> unfollow() async {
    final topic = _saved.reportTopic;
    if (topic != null) await _fcm.unsubscribe(topic);
    await _saved.clearReportFollow();
  }
}

/// Sin push (web de desarrollo, modo local, pruebas).
final class NoReportPushRepository implements ReportPushRepository {
  const NoReportPushRepository();

  @override
  Future<void> follow(String uid) async {}

  @override
  Future<void> unfollow() async {}
}
