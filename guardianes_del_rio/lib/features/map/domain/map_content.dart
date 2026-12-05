import '../../../core/domain/entities/river.dart';
import '../../../core/domain/entities/sector.dart';
import '../../../core/domain/repositories/river_repository.dart';
import 'public_report.dart';

/// Ríos, sectores y reportes aprobados del mapa.
final class MapContent {
  MapContent({
    required List<River> rivers,
    required List<Sector> sectors,
    List<PublicReport> reports = const [],
  }) : rivers = List.unmodifiable(rivers),
       sectors = List.unmodifiable(sectors),
       reports = List.unmodifiable(reports);

  final List<River> rivers;
  final List<Sector> sectors;

  /// La capa de reportes aprobados (ADR-0035), los más recientes primero.
  final List<PublicReport> reports;

  /// Los de [ids] (los que cubre una alerta vigente), en el orden de
  /// [sectors].
  List<Sector> sectorsIn(Set<String> ids) => [
    for (final sector in sectors)
      if (ids.contains(sector.id)) sector,
  ];

  List<PublicReport> reportsOf(String sectorId) => [
    for (final report in reports)
      if (report.sectorId == sectorId) report,
  ];

  /// Sectores con al menos un reporte aprobado, en el orden de [sectors].
  List<Sector> get sectorsWithReports {
    final ids = {for (final report in reports) report.sectorId};
    return [
      for (final sector in sectors)
        if (ids.contains(sector.id)) sector,
    ];
  }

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
  const GetMapContentUseCase(this._repository, this._reports);

  final RiverRepository _repository;
  final PublicReportRepository _reports;

  /// La capa de reportes es un extra: si no se puede leer (sin conexión ni
  /// caché), el mapa se muestra igual, sin ella.
  Future<MapContent> call() async {
    List<PublicReport> reports;
    try {
      reports = await _reports.getApproved();
    } on Object {
      reports = const [];
    }
    return MapContent(
      rivers: await _repository.getRivers(),
      sectors: await _repository.getSectors(),
      reports: reports,
    );
  }
}
