import '../../../core/domain/entities/river.dart';
import '../../../core/domain/entities/sector.dart';
import '../../../core/domain/entities/zone.dart';
import '../../../core/domain/repositories/river_repository.dart';

/// Ficha de un río con los datos que se derivan de sus sectores.
final class RiverDetail {
  RiverDetail({
    required this.river,
    required List<Sector> sectors,
    required List<River> allRivers,
    required this.speciesCount,
    required this.testimonyCount,
    required Set<Zone> zones,
    required Map<SectorTopic, int> sectorsByTopic,
  }) : sectors = List.unmodifiable(sectors),
       allRivers = List.unmodifiable(allRivers),
       zones = Set.unmodifiable(zones),
       sectorsByTopic = Map.unmodifiable(sectorsByTopic);

  final River river;
  final List<Sector> sectors;

  /// Todos los ríos, para ubicarlo en el mapa.
  final List<River> allRivers;
  final int speciesCount;
  final int testimonyCount;
  final Set<Zone> zones;
  final Map<SectorTopic, int> sectorsByTopic;
}

final class GetRiverDetailUseCase {
  const GetRiverDetailUseCase(this._repository);

  final RiverRepository _repository;

  Future<RiverDetail> call(String riverId) async {
    final river = await _repository.getRiver(riverId);
    final sectors = await _repository.getSectors(riverId: riverId);
    return RiverDetail(
      river: river,
      sectors: sectors,
      allRivers: await _repository.getRivers(),
      speciesCount: countDistinctSpecies(sectors),
      testimonyCount: sectors.fold(
        0,
        (total, sector) => total + sector.testimonies.length,
      ),
      zones: {for (final sector in sectors) sector.zone},
      sectorsByTopic: {
        for (final topic in SectorTopic.values)
          topic: sectors.where((s) => s.topics.contains(topic)).length,
      },
    );
  }
}

/// Ficha de un sector con los ríos que lo tocan.
final class SectorDetail {
  SectorDetail({required this.sector, required List<River> rivers})
    : rivers = List.unmodifiable(rivers);

  final Sector sector;
  final List<River> rivers;
}

final class GetSectorDetailUseCase {
  const GetSectorDetailUseCase(this._repository);

  final RiverRepository _repository;

  Future<SectorDetail> call(String sectorId) async {
    final sector = await _repository.getSector(sectorId);
    return SectorDetail(
      sector: sector,
      rivers: [
        for (final id in sector.riverIds) await _repository.getRiver(id),
      ],
    );
  }
}
