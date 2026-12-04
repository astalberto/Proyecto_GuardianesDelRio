import '../../../../core/domain/repositories/river_repository.dart';
import '../entities/flood_alert.dart';
import '../repositories/flood_alert_repository.dart';

/// Cuántos días atrás se muestran las alertas.
const recentAlertsWindow = Duration(days: 7);

/// Alertas de crecida de los últimos 7 días, la más nueva primero, con los
/// nombres de sus sectores y si siguen vigentes.
final class WatchRecentFloodAlertsUseCase {
  WatchRecentFloodAlertsUseCase(
    this._alerts,
    this._rivers, {
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final FloodAlertRepository _alerts;
  final RiverRepository _rivers;
  final DateTime Function() _now;

  Stream<List<FloodAlert>> call() async* {
    final names = await _sectorNames();
    yield* _alerts.watchSince(_now().subtract(recentAlertsWindow)).map((
      alerts,
    ) {
      final sorted = [...alerts]
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      final now = _now();
      return [
        for (final alert in sorted)
          alert.annotated([
            for (final id in alert.sectorIds) names[id] ?? id,
          ], now),
      ];
    });
  }

  /// Sin los nombres, la alerta se muestra igual con los IDs.
  Future<Map<String, String>> _sectorNames() async {
    try {
      return {
        for (final sector in await _rivers.getSectors()) sector.id: sector.name,
      };
    } on Object {
      return const {};
    }
  }
}

/// Si el teléfono puede recibir avisos y si están activados.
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
