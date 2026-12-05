import '../../../../core/domain/entities/zone.dart';
import '../entities/flood_alert_settings.dart';

/// Suscripción del teléfono a los avisos de crecida por FCM: a toda Loja
/// (`flood-alerts`) o a una zona (`flood-alerts-{zona}`), nunca a los dos.
abstract interface class AlertSubscriptionRepository {
  /// Si este teléfono puede recibir push (Android o iOS con Firebase).
  bool get isSupported;

  Future<bool> isEnabled();

  /// La zona elegida; `null` es toda Loja.
  Future<Zone?> zone();

  /// Pide el permiso de notificaciones (Android 13+) y se suscribe al tema
  /// de la zona elegida.
  Future<AlertSubscriptionResult> enable();

  /// Guarda la zona y, si los avisos están activados, cambia de tema.
  Future<void> setZone(Zone? zone);

  Future<void> disable();
}
