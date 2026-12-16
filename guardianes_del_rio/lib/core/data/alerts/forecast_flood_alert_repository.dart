import '../../domain/entities/flood_alert.dart';
import '../../domain/entities/river_flow.dart';
import '../../domain/repositories/flood_alert_repository.dart';
import '../../domain/repositories/river_flow_repository.dart';

/// Alertas de crecida sin backend (modo local, ADR-0040). Sin nadie que cree
/// `alerts/`, la app las saca del mismo pronóstico que muestra Eco-Datos, con
/// la regla del backend (ADR-0031): el máximo de las próximas 72 horas contra
/// los umbrales de vigilancia y de alerta de cada tramo.
///
/// Solo dice lo que el pronóstico de ahora muestra: no guarda las alertas que
/// ya pasaron ni trae las advertencias del INAMHI, que necesitan el backend.
final class ForecastFloodAlertRepository implements FloodAlertRepository {
  ForecastFloodAlertRepository(this._flows, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  /// Como en el backend: la alerta sigue vigente 12 horas después del pico.
  static const validAfterPeak = Duration(hours: 12);

  final RiverFlowRepository _flows;
  final DateTime Function() _now;

  @override
  Stream<List<FloodAlert>> watchSince(DateTime since) =>
      _flows.watchForecasts().map((forecasts) {
        final now = _now();
        return [for (final forecast in forecasts) ?_alert(forecast, now)];
      });

  static FloodAlert? _alert(ReachForecast forecast, DateTime now) {
    final flow = ReachFlow.ahead(forecast, now);
    final level = flow?.level;
    if (flow == null || level == null) return null;
    final peak = flow.peak;
    final afterPeak = peak.at.add(validAfterPeak);
    final atLeast = now.add(validAfterPeak);
    return FloodAlert(
      // El mismo ID que pondría el backend: el día del pico, el tramo y el nivel.
      id: '${_day(peak.at.toLocal())}_${forecast.id}_${level.name}',
      label: forecast.label,
      level: level,
      riverId: forecast.riverId,
      peakFlow: peak.flow,
      peakAt: peak.at,
      createdAt: forecast.updatedAt,
      expiresAt: afterPeak.isAfter(atLeast) ? afterPeak : atLeast,
      sectorIds: forecast.sectorIds,
    );
  }

  static String _day(DateTime date) =>
      '${date.year}'
      '${date.month.toString().padLeft(2, '0')}'
      '${date.day.toString().padLeft(2, '0')}';
}
