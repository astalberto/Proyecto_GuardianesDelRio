import '../../../../core/domain/entities/river_flow.dart';
import '../../../../core/domain/repositories/river_flow_repository.dart';
import '../../../../core/domain/repositories/river_repository.dart';

/// Caudal estimado de cada tramo, de ahora a 3 días, con los nombres de sus
/// sectores (ADR-0039). Un pronóstico que ya se acabó no se muestra
/// ([ReachFlow.ahead]).
final class WatchRiverFlowsUseCase {
  WatchRiverFlowsUseCase(this._flows, this._rivers, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final RiverFlowRepository _flows;
  final RiverRepository _rivers;
  final DateTime Function() _now;

  Stream<List<ReachFlow>> call() async* {
    final names = await _sectorNames();
    yield* _flows.watchForecasts().map((forecasts) {
      final now = _now();
      return [
        for (final forecast in forecasts)
          ?ReachFlow.ahead(
            forecast,
            now,
            sectorNames: [for (final id in forecast.sectorIds) names[id] ?? id],
          ),
      ];
    });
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
