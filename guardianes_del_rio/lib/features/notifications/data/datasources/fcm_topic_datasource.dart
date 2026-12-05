import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// Tema de FCM de las alertas de crecida de toda Loja. Es contrato con el
/// backend (`FLOOD_TOPIC` en `backend/app/services/flood_watch.py`,
/// API_CONTRACTS).
const floodAlertsTopic = 'flood-alerts';

/// El tema de una zona (`flood-alerts-sur`, `-centro`, `-norte`), o el de
/// toda Loja si [zoneId] es `null` (ADR-0037).
String floodAlertsTopicFor(String? zoneId) =>
    zoneId == null ? floodAlertsTopic : '$floodAlertsTopic-$zoneId';

/// FCM por tema (ADR-0031 y ADR-0037): el teléfono se suscribe al tema de
/// toda Loja o al de su zona, y el backend envía a esos temas. Nadie guarda el token del teléfono.
class FcmTopicDataSource {
  FcmTopicDataSource([FirebaseMessaging? messaging])
    : _messaging = messaging ?? FirebaseMessaging.instance;

  final FirebaseMessaging _messaging;

  /// Pide el permiso de notificaciones (Android 13+ e iOS). `true` si lo dio.
  Future<bool> requestPermission() async {
    final settings = await _messaging.requestPermission();
    return switch (settings.authorizationStatus) {
      AuthorizationStatus.authorized || AuthorizationStatus.provisional => true,
      _ => false,
    };
  }

  /// Si el permiso sigue dado (se puede quitar desde los ajustes del sistema).
  Future<bool> hasPermission() async {
    final settings = await _messaging.getNotificationSettings();
    return switch (settings.authorizationStatus) {
      AuthorizationStatus.authorized || AuthorizationStatus.provisional => true,
      _ => false,
    };
  }

  /// En iOS el push necesita APNs, que todavía no está configurado (TODOS):
  /// sin token de APNs, suscribirse falla.
  Future<bool> canReceive() async {
    if (defaultTargetPlatform != TargetPlatform.iOS) return true;
    return await _messaging.getAPNSToken() != null;
  }

  Future<void> subscribe(String topic) => _messaging.subscribeToTopic(topic);

  Future<void> unsubscribe(String topic) =>
      _messaging.unsubscribeFromTopic(topic);
}
