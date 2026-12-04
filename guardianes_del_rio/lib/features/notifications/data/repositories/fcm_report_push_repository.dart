import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/data/api/account_api.dart';
import '../../domain/repositories/report_push_repository.dart';
import '../datasources/fcm_topic_datasource.dart';

/// El tema de la cuenta sale de `POST /me` (idempotente) y el teléfono lo
/// recuerda, con su `uid`, para no pedirlo en cada inicio y para poder
/// desuscribirse al salir: FCM no deja preguntar a qué temas está suscrito.
final class FcmReportPushRepository implements ReportPushRepository {
  const FcmReportPushRepository(this._fcm, this._api, this._preferences);

  final FcmTopicDataSource _fcm;
  final AccountApi _api;
  final SharedPreferences _preferences;

  static const _uidKey = 'report_push_uid_v1';
  static const _topicKey = 'report_push_topic_v1';

  @override
  Future<void> follow(String uid) async {
    if (_preferences.getString(_uidKey) == uid) return;
    await unfollow();
    final topic = (await _api.ensure())['pushTopic'];
    if (topic is! String || topic.isEmpty) return;
    await _fcm.subscribe(topic);
    await _preferences.setString(_uidKey, uid);
    await _preferences.setString(_topicKey, topic);
  }

  @override
  Future<void> unfollow() async {
    final topic = _preferences.getString(_topicKey);
    if (topic != null) await _fcm.unsubscribe(topic);
    await _preferences.remove(_uidKey);
    await _preferences.remove(_topicKey);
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
