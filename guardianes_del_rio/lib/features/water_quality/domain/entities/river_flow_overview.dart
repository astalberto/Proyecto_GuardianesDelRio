import '../../../../core/domain/entities/flood_alert.dart';
import '../../../../core/domain/entities/river_flow.dart';

/// El caudal de un río en una sola tarjeta (carrusel de Eco-Datos, ADR-0040).
///
/// Un río puede tener varios tramos vigilados. La tarjeta muestra el que más
/// preocupa: el de mayor nivel y, a igual nivel, el que más se acerca a su
/// nivel de vigilancia. Así un río nunca parece más tranquilo de lo que está.
/// El detalle de abajo empieza por ese mismo tramo.
final class RiverFlowOverview {
  const RiverFlowOverview._(this.reaches);

  /// El resumen de [riverId] entre los tramos de todos los ríos; `null` si el
  /// río no tiene ningún tramo con pronóstico.
  static RiverFlowOverview? of(String riverId, Iterable<ReachFlow> flows) {
    final reaches = <ReachFlow>[];
    for (final flow in flows) {
      if (flow.reach.riverId != riverId) continue;
      // A igual preocupación, se mantiene el orden del río (de sur a norte).
      final at = reaches.indexWhere((other) => _worries(flow, than: other));
      at < 0 ? reaches.add(flow) : reaches.insert(at, flow);
    }
    return reaches.isEmpty ? null : RiverFlowOverview._(reaches);
  }

  /// Los tramos del río, del que más preocupa al que menos.
  final List<ReachFlow> reaches;

  /// El tramo que se muestra en la tarjeta.
  ReachFlow get lead => reaches.first;

  /// El nivel del río: el del tramo que más preocupa.
  FloodLevel? get level => lead.level;

  /// Si [flow] preocupa más que [than]: primero por su nivel y, a igual nivel,
  /// por qué parte del nivel de vigilancia alcanza su máximo previsto.
  static bool _worries(ReachFlow flow, {required ReachFlow than}) {
    final (a, b) = (_rank(flow.level), _rank(than.level));
    if (a != b) return a > b;
    return _share(flow) > _share(than);
  }

  static int _rank(FloodLevel? level) => switch (level) {
    FloodLevel.warning => 2,
    FloodLevel.watch => 1,
    null => 0,
  };

  static double _share(ReachFlow flow) => flow.peak.flow / flow.reach.watchFlow;
}
