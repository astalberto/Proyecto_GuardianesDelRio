import '../../../../core/domain/entities/zone.dart';
import '../entities/flood_alert_settings.dart';
import '../repositories/alert_subscription_repository.dart';

/// Si el teléfono puede recibir avisos, si están activados y de qué zona.
final class GetFloodAlertSettingsUseCase {
  const GetFloodAlertSettingsUseCase(this._subscription);

  final AlertSubscriptionRepository _subscription;

  Future<FloodAlertSettings> call() async {
    if (!_subscription.isSupported) {
      return const FloodAlertSettings(supported: false, enabled: false);
    }
    return FloodAlertSettings(
      supported: true,
      enabled: await _subscription.isEnabled(),
      zone: await _subscription.zone(),
    );
  }
}

/// Activa o desactiva los avisos de crecida.
final class SetFloodAlertsEnabledUseCase {
  const SetFloodAlertsEnabledUseCase(this._subscription);

  final AlertSubscriptionRepository _subscription;

  Future<AlertSubscriptionResult> call({required bool enabled}) async {
    if (!_subscription.isSupported) return AlertSubscriptionResult.unavailable;
    if (enabled) return _subscription.enable();
    await _subscription.disable();
    return AlertSubscriptionResult.disabled;
  }
}

/// Elige de qué zona llegan los avisos (`null` = toda Loja).
final class SetFloodAlertZoneUseCase {
  const SetFloodAlertZoneUseCase(this._subscription);

  final AlertSubscriptionRepository _subscription;

  Future<void> call(Zone? zone) async {
    if (!_subscription.isSupported) return;
    await _subscription.setZone(zone);
  }
}
