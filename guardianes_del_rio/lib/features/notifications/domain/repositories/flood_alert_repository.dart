import '../entities/flood_alert.dart';

/// Alertas de crecida recientes (`alerts/` en Firestore, ADR-0031).
abstract interface class FloodAlertRepository {
  /// Las creadas desde [since], en vivo. Lanza un `Failure` si no se pueden leer.
  Stream<List<FloodAlert>> watchSince(DateTime since);
}

/// Suscripción del teléfono al tema de FCM de las alertas de crecida.
abstract interface class AlertSubscriptionRepository {
  /// Si este teléfono puede recibir push (Android o iOS con Firebase).
  bool get isSupported;

  Future<bool> isEnabled();

  /// Pide el permiso de notificaciones (Android 13+) y se suscribe.
  Future<AlertSubscriptionResult> enable();

  Future<void> disable();
}
