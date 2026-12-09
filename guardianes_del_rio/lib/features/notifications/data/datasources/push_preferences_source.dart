import 'package:shared_preferences/shared_preferences.dart';

/// Lo que el teléfono recuerda de los avisos push en `shared_preferences`:
/// FCM no deja preguntar a qué temas está suscrito. Las claves no cambian de
/// nombre, para no perder lo que ya guardó una versión anterior.
final class PushPreferencesSource {
  const PushPreferencesSource(this._preferences);

  final SharedPreferences _preferences;

  static const _alertsEnabledKey = 'flood_alerts_enabled_v1';

  /// El `id` de la zona (`sur`, `centro`, `norte`); sin valor, toda Loja.
  static const _alertsZoneKey = 'flood_alerts_zone_v1';

  /// El tema que quedó por dejar cuando falló la desuscripción al cambiar de
  /// zona.
  static const _topicToLeaveKey = 'flood_alerts_leave_v1';

  static const _reportUidKey = 'report_push_uid_v1';
  static const _reportTopicKey = 'report_push_topic_v1';

  // Avisos de crecida (ADR-0037).

  bool get alertsEnabled => _preferences.getBool(_alertsEnabledKey) ?? false;

  Future<void> setAlertsEnabled(bool enabled) =>
      _preferences.setBool(_alertsEnabledKey, enabled);

  String? get alertsZoneId => _preferences.getString(_alertsZoneKey);

  /// Sin [id], toda Loja.
  Future<void> setAlertsZoneId(String? id) => id == null
      ? _preferences.remove(_alertsZoneKey)
      : _preferences.setString(_alertsZoneKey, id);

  String? get topicToLeave => _preferences.getString(_topicToLeaveKey);

  Future<void> setTopicToLeave(String? topic) => topic == null
      ? _preferences.remove(_topicToLeaveKey)
      : _preferences.setString(_topicToLeaveKey, topic);

  // Aviso de un reporte (ADR-0034).

  /// La cuenta que sigue este teléfono, o `null` si no sigue ninguna.
  String? get reportUid => _preferences.getString(_reportUidKey);

  String? get reportTopic => _preferences.getString(_reportTopicKey);

  Future<void> setReportFollow(String uid, String topic) async {
    await _preferences.setString(_reportUidKey, uid);
    await _preferences.setString(_reportTopicKey, topic);
  }

  Future<void> clearReportFollow() async {
    await _preferences.remove(_reportUidKey);
    await _preferences.remove(_reportTopicKey);
  }
}
