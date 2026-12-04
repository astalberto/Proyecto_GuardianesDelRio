import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/error/failure.dart';
import '../../domain/entities/flood_alert.dart';
import '../../domain/repositories/flood_alert_repository.dart';
import '../datasources/fcm_topic_datasource.dart';

/// Suscripción al tema de FCM. El teléfono recuerda si la activó, porque FCM
/// no deja preguntar a qué temas está suscrito; el permiso se consulta cada vez.
final class FcmAlertSubscriptionRepository
    implements AlertSubscriptionRepository {
  const FcmAlertSubscriptionRepository(this._fcm, this._preferences);

  final FcmTopicDataSource _fcm;
  final SharedPreferences _preferences;

  static const _key = 'flood_alerts_enabled_v1';

  @override
  bool get isSupported => true;

  /// Activado = el teléfono lo recuerda y el permiso sigue dado. Si es así,
  /// vuelve a suscribirse (no hace nada si ya lo estaba): una reinstalación
  /// restaura la preferencia con la copia de Android, pero no la suscripción.
  @override
  Future<bool> isEnabled() async {
    if (!(_preferences.getBool(_key) ?? false)) return false;
    try {
      if (!await _fcm.hasPermission()) return false;
      await _fcm.subscribe();
    } on Object {
      // Sin red se queda como estaba: lo intenta la próxima vez.
    }
    return true;
  }

  @override
  Future<AlertSubscriptionResult> enable() async {
    try {
      if (!await _fcm.canReceive()) return AlertSubscriptionResult.unavailable;
      if (!await _fcm.requestPermission()) {
        return AlertSubscriptionResult.permissionDenied;
      }
      await _fcm.subscribe();
    } on Object catch (error) {
      throw NetworkFailure('No se pudo activar los avisos: $error');
    }
    await _preferences.setBool(_key, true);
    return AlertSubscriptionResult.enabled;
  }

  @override
  Future<void> disable() async {
    try {
      await _fcm.unsubscribe();
    } on Object catch (error) {
      throw NetworkFailure('No se pudo desactivar los avisos: $error');
    }
    await _preferences.setBool(_key, false);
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
  Future<AlertSubscriptionResult> enable() async =>
      AlertSubscriptionResult.unavailable;

  @override
  Future<void> disable() async {}
}
