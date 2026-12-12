import '../entities/river_flow.dart';

/// Caudal estimado de los tramos de río vigilados (ADR-0039).
abstract interface class RiverFlowRepository {
  /// Los tramos con pronóstico, de aguas arriba a aguas abajo, y otra vez cada
  /// vez que cambian. Uno sin datos no viene en la lista. Lanza un `Failure`
  /// si no se pudo leer ninguno.
  Stream<List<ReachForecast>> watchForecasts();
}
