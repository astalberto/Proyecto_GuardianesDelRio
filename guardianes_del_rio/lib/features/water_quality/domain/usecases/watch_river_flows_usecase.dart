import '../../../../core/domain/repositories/river_repository.dart';
import '../entities/river_flow.dart';
import '../repositories/river_flow_repository.dart';

/// Caudal estimado de cada tramo, de ahora a 3 días, con los nombres de sus
/// sectores (ADR-0039). Un pronóstico que ya se acabó no se muestra: sería un
/// dato del pasado con cara de actual.
final class WatchRiverFlowsUseCase {
  WatchRiverFlowsUseCase(this._flows, this._rivers, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  /// Hasta dónde mira, igual que las alertas de crecida (ADR-0031).
  static const horizon = Duration(hours: 72);

  final RiverFlowRepository _flows;
  final RiverRepository _rivers;
  final DateTime Function() _now;

  Stream<List<ReachFlow>> call() async* {
    final names = await _sectorNames();
    yield* _flows.watchForecasts().map((forecasts) {
      final now = _now();
      return [for (final forecast in forecasts) ?_ahead(forecast, names, now)];
    });
  }

  static ReachFlow? _ahead(
    ReachForecast forecast,
    Map<String, String> names,
    DateTime now,
  ) {
    final points = forecast.points;
    final last = points.lastIndexWhere((point) => !point.at.isAfter(now));
    final end = now.add(horizon);
    final ahead = [
      ...points.skip(last < 0 ? 0 : last).takeWhile((p) => !p.at.isAfter(end)),
    ];
    if (ahead.length < 2) return null;
    return ReachFlow(
      reach: forecast,
      sectorNames: [for (final id in forecast.sectorIds) names[id] ?? id],
      points: ahead,
      now: now,
    );
  }

  /// Sin los nombres, el caudal se muestra igual con los IDs.
  Future<Map<String, String>> _sectorNames() async {
    try {
      return {
        for (final sector in await _rivers.getSectors())
          sector.id: sector.shortName,
      };
    } on Object {
      return const {};
    }
  }
}
