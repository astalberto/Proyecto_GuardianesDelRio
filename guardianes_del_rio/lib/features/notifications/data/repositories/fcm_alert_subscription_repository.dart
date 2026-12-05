import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/domain/entities/zone.dart';
import '../../../../core/error/failure.dart';
import '../../domain/entities/flood_alert_settings.dart';
import '../../domain/repositories/alert_subscription_repository.dart';
import '../datasources/fcm_topic_datasource.dart';

/// Suscripción al tema de FCM. El teléfono recuerda si la activó y de qué
/// zona, porque FCM no deja preguntar a qué temas está suscrito; el permiso
/// se consulta cada vez.
final class FcmAlertSubscriptionRepository
    implements AlertSubscriptionRepository {
  const FcmAlertSubscriptionRepository(this._fcm, this._preferences);

  final FcmTopicDataSource _fcm;
  final SharedPreferences _preferences;

  static const _enabledKey = 'flood_alerts_enabled_v1';

  /// El `id` de la zona (`sur`, `centro`, `norte`); sin valor, toda Loja.
  static const _zoneKey = 'flood_alerts_zone_v1';

  /// El tema que quedó por dejar cuando falló la desuscripción al cambiar de
  /// zona; se deja en el próximo [isEnabled].
  static const _leaveKey = 'flood_alerts_leave_v1';

  @override
  bool get isSupported => true;

  bool get _enabled => _preferences.getBool(_enabledKey) ?? false;

  Zone? get _zone {
    final id = _preferences.getString(_zoneKey);
    if (id == null) return null;
    for (final zone in Zone.values) {
      if (zone.id == id) return zone;
    }
    return null;
  }

  String get _topic => floodAlertsTopicFor(_zone?.id);

  /// Activado = el teléfono lo recuerda y el permiso sigue dado. Si es así,
  /// vuelve a suscribirse (no hace nada si ya lo estaba): una reinstalación
  /// restaura la preferencia con la copia de Android, pero no la suscripción.
  @override
  Future<bool> isEnabled() async {
    if (!_enabled) return false;
    try {
      if (!await _fcm.hasPermission()) return false;
      await _fcm.subscribe(_topic);
      if (_preferences.getString(_leaveKey) case final leave?) {
        await _fcm.unsubscribe(leave);
        await _preferences.remove(_leaveKey);
      }
    } on Object {
      // Sin red se queda como estaba: lo intenta la próxima vez.
    }
    return true;
  }

  @override
  Future<Zone?> zone() async => _zone;

  @override
  Future<AlertSubscriptionResult> enable() async {
    try {
      if (!await _fcm.canReceive()) return AlertSubscriptionResult.unavailable;
      if (!await _fcm.requestPermission()) {
        return AlertSubscriptionResult.permissionDenied;
      }
      await _fcm.subscribe(_topic);
    } on Object catch (error) {
      throw NetworkFailure('No se pudo activar los avisos: $error');
    }
    await _preferences.setBool(_enabledKey, true);
    return AlertSubscriptionResult.enabled;
  }

  /// Con los avisos activados, se suscribe al tema nuevo antes de dejar el
  /// viejo: si falla a la mitad, llega de más, no de menos. Si solo falla
  /// dejar el viejo, la zona nueva ya vale y el viejo se deja más tarde.
  @override
  Future<void> setZone(Zone? zone) async {
    final previous = _topic;
    final next = floodAlertsTopicFor(zone?.id);
    final changes = _enabled && next != previous;
    if (changes) {
      try {
        await _fcm.subscribe(next);
      } on Object catch (error) {
        throw NetworkFailure(
          'No se pudo cambiar la zona de los avisos: $error',
        );
      }
    }
    if (zone == null) {
      await _preferences.remove(_zoneKey);
    } else {
      await _preferences.setString(_zoneKey, zone.id);
    }
    if (!changes) return;
    try {
      await _fcm.unsubscribe(previous);
      await _preferences.remove(_leaveKey);
    } on Object {
      await _preferences.setString(_leaveKey, previous);
    }
  }

  @override
  Future<void> disable() async {
    try {
      await _fcm.unsubscribe(_topic);
    } on Object catch (error) {
      throw NetworkFailure('No se pudo desactivar los avisos: $error');
    }
    await _preferences.setBool(_enabledKey, false);
  }
}

/// Sin push (web de desarrollo, sin Firebase): las alertas se miran en la app.
final class NoPushSubscriptionRepository
    implements AlertSubscriptionRepository {
  const NoPushSubscriptionRepository();

  @override
  bool get isSupported => false;

  @override
  Future<bool> isEnabled() async => false;

  @override
  Future<Zone?> zone() async => null;

  @override
  Future<AlertSubscriptionResult> enable() async =>
      AlertSubscriptionResult.unavailable;

  @override
  Future<void> setZone(Zone? zone) async {}

  @override
  Future<void> disable() async {}
}
