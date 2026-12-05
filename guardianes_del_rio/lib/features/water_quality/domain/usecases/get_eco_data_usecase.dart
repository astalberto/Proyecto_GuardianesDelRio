import '../../../../core/domain/entities/river.dart';
import '../../../../core/domain/entities/sector.dart';
import '../../../../core/domain/repositories/river_repository.dart';
import '../entities/river_eco_data.dart';

/// Indicadores editoriales de cada río a partir de sus sectores (RF-05).
/// Mientras no haya proveedor de calidad del agua (decisión D5), es lo que
/// la app puede decir sin inventar mediciones.
final class GetEcoDataUseCase {
  const GetEcoDataUseCase(this._rivers);

  final RiverRepository _rivers;

  Future<List<RiverEcoData>> call() async {
    final rivers = await _rivers.getRivers();
    return [
      for (final river in rivers)
        _build(river, await _rivers.getSectors(riverId: river.id)),
    ];
  }

  static RiverEcoData _build(River river, List<Sector> sectors) {
    int count(bool Function(Sector) test) => sectors.where(test).length;
    SectorFact<T>? first<T>(T? Function(Sector) read) {
      for (final sector in sectors) {
        final value = read(sector);
        if (value != null) {
          return SectorFact(
            sectorId: sector.id,
            sectorName: sector.name,
            value: value,
          );
        }
      }
      return null;
    }

    return RiverEcoData(
      river: river,
      sectorCount: sectors.length,
      pollutionSectors: count((s) => s.topics.contains(SectorTopic.pollution)),
      floodSectors: count((s) => s.topics.contains(SectorTopic.flood)),
      landslideSectors: count((s) => s.topics.contains(SectorTopic.landslide)),
      sewerageSectors: count((s) => s.coverage[BasicService.sewerage] == true),
      speciesCount: countDistinctSpecies(sectors),
      waterTreatment: first((sector) => sector.waterTreatment),
      rainfallEvent: first((sector) => sector.rainfallEvent),
    );
  }
}
