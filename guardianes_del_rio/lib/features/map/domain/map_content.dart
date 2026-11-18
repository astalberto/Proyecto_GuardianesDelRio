import '../../../core/domain/entities/river.dart';
import '../../../core/domain/entities/sector.dart';
import '../../../core/domain/repositories/river_repository.dart';

/// Ríos y sectores del mapa.
final class MapContent {
  MapContent({required List<River> rivers, required List<Sector> sectors})
    : rivers = List.unmodifiable(rivers),
      sectors = List.unmodifiable(sectors);

  final List<River> rivers;
  final List<Sector> sectors;

  River? riverById(String id) {
    for (final river in rivers) {
      if (river.id == id) return river;
    }
    return null;
  }

  Sector? sectorById(String id) {
    for (final sector in sectors) {
      if (sector.id == id) return sector;
    }
    return null;
  }

  /// Sectores que documentan [topic]; todos si es `null`.
  List<Sector> sectorsFor(SectorTopic? topic) => topic == null
      ? sectors
      : [
          for (final sector in sectors)
            if (sector.topics.contains(topic)) sector,
        ];

  List<Sector> sectorsOfRiver(String riverId) => [
    for (final sector in sectors)
      if (sector.riverIds.contains(riverId)) sector,
  ];
}

final class GetMapContentUseCase {
  const GetMapContentUseCase(this._repository);

  final RiverRepository _repository;

  Future<MapContent> call() async => MapContent(
    rivers: await _repository.getRivers(),
    sectors: await _repository.getSectors(),
  );
}
