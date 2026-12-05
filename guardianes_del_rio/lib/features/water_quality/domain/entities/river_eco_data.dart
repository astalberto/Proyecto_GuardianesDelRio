import '../../../../core/domain/entities/river.dart';
import '../../../../core/domain/entities/sector.dart';

/// Estado editorial de un río (RF-05): **no es una medición**. Se deriva de
/// lo que el periódico documenta en sus sectores, con una regla que la
/// pantalla muestra.
enum EcoStatus {
  stable('Estable'),
  watch('Atención'),
  needsCare('Necesita cuidado');

  const EcoStatus(this.label);

  final String label;
}

/// Dato del periódico asociado al sector donde se documentó.
final class SectorFact<T> {
  const SectorFact({
    required this.sectorId,
    required this.sectorName,
    required this.value,
  });

  /// Para enlazar el dato con la ficha del sector (ADR-0036).
  final String sectorId;
  final String sectorName;
  final T value;
}

/// Indicadores de un río según el periódico del taller (fuente editorial):
/// cuántos de sus sectores documentan cada problema y qué tiene a favor.
final class RiverEcoData {
  const RiverEcoData({
    required this.river,
    required this.sectorCount,
    required this.pollutionSectors,
    required this.floodSectors,
    required this.landslideSectors,
    required this.sewerageSectors,
    required this.speciesCount,
    this.waterTreatment,
    this.rainfallEvent,
  });

  final River river;
  final int sectorCount;
  final int pollutionSectors;
  final int floodSectors;
  final int landslideSectors;

  /// Sectores con alcantarillado.
  final int sewerageSectors;

  /// Especies distintas registradas a lo largo del río.
  final int speciesCount;
  final SectorFact<WaterTreatment>? waterTreatment;
  final SectorFact<RainfallEvent>? rainfallEvent;

  /// "Necesita cuidado" si la mitad o más de sus sectores documentan
  /// contaminación; "Atención" si alguno; si no, "Estable".
  EcoStatus get status {
    if (sectorCount == 0 || pollutionSectors == 0) return EcoStatus.stable;
    return pollutionSectors * 2 >= sectorCount
        ? EcoStatus.needsCare
        : EcoStatus.watch;
  }
}
