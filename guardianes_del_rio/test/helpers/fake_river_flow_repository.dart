import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/features/water_quality/domain/entities/river_flow.dart';
import 'package:guardianes_del_rio/features/water_quality/domain/repositories/river_flow_repository.dart';

/// Pronóstico de prueba: un punto cada 3 horas desde [from], con los umbrales
/// reales del tramo del centro del Malacatos.
ReachForecast testForecast({
  required DateTime from,
  required List<double> flows,
  String id = 'malacatos-centro',
  String riverId = 'malacatos',
  String label = 'río Malacatos (centro)',
  List<String> sectorIds = const ['A3'],
  double watchFlow = 21.8,
  double warningFlow = 30.6,
  DateTime? updatedAt,
}) => ReachForecast(
  id: id,
  riverId: riverId,
  label: label,
  sectorIds: sectorIds,
  points: [
    for (final (index, flow) in flows.indexed)
      FlowPoint(from.add(Duration(hours: 3 * index)), flow),
  ],
  watchFlow: watchFlow,
  warningFlow: warningFlow,
  updatedAt: updatedAt ?? from,
);

/// [forecast] listo para mostrar a la hora [now], con todos sus puntos.
ReachFlow testReachFlow(
  ReachForecast forecast, {
  required DateTime now,
  List<String> sectorNames = const ['La Tebaida'],
}) => ReachFlow(
  reach: forecast,
  sectorNames: sectorNames,
  points: forecast.points,
  now: now,
);

/// Caudal sin red. Sin datos propios da un día tranquilo en el Malacatos y
/// nada en los demás ríos.
final class FakeRiverFlowRepository implements RiverFlowRepository {
  FakeRiverFlowRepository([List<ReachForecast>? forecasts, this.failure])
    : _forecasts =
          forecasts ??
          [
            testForecast(
              from: DateTime.now().subtract(const Duration(hours: 1)),
              flows: const [0.9, 0.9, 1.2, 1.1, 0.8, 0.8],
            ),
          ];

  final List<ReachForecast> _forecasts;

  /// Si no es `null`, leer el caudal da este error. Se apaga poniéndolo en
  /// `null` (volvió la conexión).
  Failure? failure;

  /// Cuántas veces se pidió.
  int requests = 0;

  @override
  Stream<List<ReachForecast>> watchForecasts() {
    requests++;
    return switch (failure) {
      final failure? => Stream.error(failure),
      null => Stream.value(_forecasts),
    };
  }
}
