import '../../../../core/data/content/content_source.dart';
import '../../../../core/error/failure.dart';
import '../../domain/entities/river_flow.dart';
import '../../domain/repositories/river_flow_repository.dart';
import '../datasources/geoglows_datasource.dart';

/// El caudal sin backend (modo local, ADR-0039): pide a GEOGLOWS cada tramo de
/// `assets/content/flow_reaches.json`, los mismos que vigila el backend y con
/// los mismos umbrales.
final class GeoglowsRiverFlowRepository implements RiverFlowRepository {
  GeoglowsRiverFlowRepository(
    this._source,
    this._content, {
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final GeoglowsDataSource _source;
  final ContentSource _content;
  final DateTime Function() _now;

  @override
  Stream<List<ReachForecast>> watchForecasts() => Stream.fromFuture(_load());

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
