import '../content/content_source.dart';
import '../../error/failure.dart';
import '../../domain/entities/river_flow.dart';
import '../../domain/repositories/river_flow_repository.dart';
import 'geoglows_datasource.dart';

/// El caudal sin backend (modo local, ADR-0039): pide a GEOGLOWS cada tramo de
/// `assets/content/flow_reaches.json`, los mismos que vigila el backend y con
/// los mismos umbrales.
final class GeoglowsRiverFlowRepository implements RiverFlowRepository {
  GeoglowsRiverFlowRepository(
    this._source,
    this._content, {
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  /// Eco-Datos y las alertas del modo local (ADR-0040) leen el mismo
  /// pronóstico: se reusa este rato para no pedirle dos veces lo mismo a
  /// GEOGLOWS, que lo actualiza una vez al día.
  static const reuseFor = Duration(minutes: 30);

  final GeoglowsDataSource _source;
  final ContentSource _content;
  final DateTime Function() _now;
  ({DateTime at, Future<List<ReachForecast>> load})? _last;

  @override
  Stream<List<ReachForecast>> watchForecasts() =>
      Stream.fromFuture(_forecasts());

  Future<List<ReachForecast>> _forecasts() {
    final now = _now();
    if (_last case (:final at, :final load)
        when now.difference(at) < reuseFor) {
      return load;
    }
    final load = _load();
    _last = (at: now, load: load);
    // Un error no se guarda: "Intentar otra vez" vuelve a pedirlo.
    load.then<void>(
      (_) {},
      onError: (Object _) {
        if (identical(_last?.load, load)) _last = null;
      },
    );
    return load;
  }

  Future<List<ReachForecast>> _load() async {
    final reaches = (await _content.load('flow_reaches'))! as List<Object?>;
    Failure? failure;
    final forecasts = await Future.wait([
      for (final reach in reaches)
        _forecast(reach! as Map<String, dynamic>).then<ReachForecast?>(
          (forecast) => forecast,
          // Un tramo que falla no deja sin caudal a los demás.
          onError: (Object error) {
            failure ??= _toFailure(error);
            return null;
          },
        ),
    ]);
    final found = [for (final forecast in forecasts) ?forecast];
    if (found.isEmpty && failure != null) throw failure!;
    return found;
  }

  Future<ReachForecast> _forecast(Map<String, dynamic> reach) async {
    final points = await _source.forecast(reach['geoglowsRiverId'] as int);
    final thresholds = reach['thresholds'] as Map<String, dynamic>;
    return ReachForecast(
      id: reach['id'] as String,
      riverId: reach['riverId'] as String,
      label: reach['label'] as String,
      sectorIds: (reach['sectorIds'] as List<Object?>).cast<String>(),
      points: [for (final (:at, :flow) in points) FlowPoint(at, flow)],
      watchFlow: (thresholds['watch'] as num).toDouble(),
      warningFlow: (thresholds['warning'] as num).toDouble(),
      updatedAt: _now(),
    );
  }

  /// Una respuesta que no sirve es un problema de GEOGLOWS, no de la conexión.
  static Failure _toFailure(Object error) => error is FormatException
      ? ServerFailure('$error')
      : NetworkFailure('$error');
}
