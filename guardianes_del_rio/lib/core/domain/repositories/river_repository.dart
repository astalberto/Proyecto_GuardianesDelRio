import '../entities/river.dart';
import '../entities/sector.dart';
import '../entities/zone.dart';

/// Catálogo de ríos y sectores (API_CONTRACTS.md §2).
///
/// Vive en `core/` porque lo consumen `rivers`, `map`, `home`, `reports` y
/// `water_quality`, y una feature no puede importar a otra (regla 4). Lanza un
/// `Failure` si algo falla y `NotFoundFailure` si el ID no existe.
abstract interface class RiverRepository {
  Future<List<River>> getRivers();

  Future<River> getRiver(String riverId);

  /// Sectores en el orden del recorrido del agua (Sur → Centro → Norte). Con
  /// [riverId] o [zone], solo los que correspondan.
  Future<List<Sector>> getSectors({String? riverId, Zone? zone});

  Future<Sector> getSector(String sectorId);
}
