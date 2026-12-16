import '../../../../core/domain/repositories/river_repository.dart';
import '../entities/river_flow_overview.dart';
import '../entities/river_today.dart';
import 'watch_river_flows_usecase.dart';

/// Los ríos en su orden, de sur a norte, cada uno con el tramo que más
/// preocupa (ADR-0041). Es el mismo cálculo del carrusel de Eco-Datos, así
/// Inicio y Eco-Datos nunca dicen cosas distintas del mismo río.
final class WatchRiversTodayUseCase {
  WatchRiversTodayUseCase(this._rivers, this._flows);

  final RiverRepository _rivers;
  final WatchRiverFlowsUseCase _flows;

  Stream<List<RiverToday>> call() async* {
    final rivers = [...await _rivers.getRivers()]
      ..sort((a, b) => a.order.compareTo(b.order));
    yield* _flows().map(
      (flows) => [
        for (final river in rivers)
          RiverToday(
            river: river,
            overview: RiverFlowOverview.of(river.id, flows),
          ),
      ],
    );
  }
}
