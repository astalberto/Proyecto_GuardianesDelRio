import 'zone.dart';

/// Nivel de una alerta de crecida (ADR-0031 y ADR-0032). Se muestra siempre
/// con texto, nunca solo con color (estándar §12).
enum FloodLevel {
  /// Pronóstico: el caudal de una crecida de cada 2 años. Oficial: severidad
  /// moderada del INAMHI.
  watch,

  /// Pronóstico: el caudal de una crecida de cada 5 años. Oficial: severidad
  /// fuerte o extrema del INAMHI.
  warning,
}

/// De dónde sale una alerta. La app lo dice siempre: no es lo mismo una
/// advertencia oficial que un pronóstico de un modelo.
enum FloodAlertSource {
  /// Caudal pronosticado por GEOGLOWS para un tramo de río (ADR-0031). Es un
  /// modelo, no una medición ni una alerta oficial.
  forecast,

  /// Advertencia oficial del INAMHI, leída de su feed CAP (ADR-0032).
  official,
}

/// Una alerta de `alerts/{id}`. La crea el backend y no lleva ningún dato
/// personal.
///
/// Vive en `core/` porque la muestran Eco-Datos (water_quality), Inicio (home)
/// y el mapa (map), y una feature no puede importar a otra (regla 4). Los
/// avisos en el teléfono siguen en `features/notifications`.
final class FloodAlert {
  const FloodAlert({
    required this.id,
    required this.label,
    required this.level,
    required this.createdAt,
    required this.expiresAt,
    this.source = FloodAlertSource.forecast,
    this.riverId,
    this.peakFlow,
    this.peakAt,
    this.startsAt,
    this.issuer,
    this.instruction,
    this.url,
    this.sectorIds = const [],
    this.sectorNames = const [],
    this.active = false,
  });

  final String id;
  final FloodAlertSource source;

  /// Pronóstico: el tramo, "río Malacatos (centro)". Oficial: el evento,
  /// "Lluvias y tormentas eléctricas".
  final String label;
  final FloodLevel level;

  /// Solo en un pronóstico: el río, el caudal del pico en m³/s y cuándo.
  final String? riverId;
  final double? peakFlow;
  final DateTime? peakAt;

  /// Solo en una advertencia oficial: desde cuándo rige y quién la emite.
  final DateTime? startsAt;
  final String? issuer;

  /// Solo en una advertencia oficial: qué pide hacer el INAMHI y el enlace a
  /// su boletín (`https`), si los trae.
  final String? instruction;
  final Uri? url;

  final DateTime createdAt;

  /// Hasta cuándo sigue vigente: 12 horas después del pico, o el vencimiento
  /// que puso el INAMHI.
  final DateTime expiresAt;
  final List<String> sectorIds;

  /// Nombres cortos de los sectores, para mostrarlos; los pone el use case.
  final List<String> sectorNames;

  /// Si sigue vigente; lo calcula el use case con su reloj.
  final bool active;

  bool get isOfficial => source == FloodAlertSource.official;

  /// Zonas de la ciudad que toca la alerta, en el orden Sur, Centro, Norte.
  List<Zone> get zones {
    final found = {for (final id in sectorIds) ?zoneOfSector(id)};
    return [
      for (final zone in Zone.values)
        if (found.contains(zone)) zone,
    ];
  }

  bool isActiveAt(DateTime now) => expiresAt.isAfter(now);

  /// La alerta lista para mostrar: con los nombres de sus sectores y si sigue
  /// vigente a la hora [now].
  FloodAlert annotated(List<String> names, DateTime now) => FloodAlert(
    id: id,
    source: source,
    label: label,
    level: level,
    riverId: riverId,
    peakFlow: peakFlow,
    peakAt: peakAt,
    startsAt: startsAt,
    issuer: issuer,
    instruction: instruction,
    url: url,
    createdAt: createdAt,
    expiresAt: expiresAt,
    sectorIds: sectorIds,
    sectorNames: names,
    active: isActiveAt(now),
  );
}

/// Zona de la ciudad de un sector, por la letra de su ID: A es Sur, B es
/// Centro y C es Norte (periódico del taller). `null` si no sigue esa forma.
/// La misma regla usa el backend (`zones_of` en `flood_watch.py`) y coincide
/// con los `sectorIds` de `firebase/seeds/zones.json`.
Zone? zoneOfSector(String sectorId) =>
    switch (sectorId.isEmpty ? '' : sectorId[0].toUpperCase()) {
      'A' => Zone.south,
      'B' => Zone.center,
      'C' => Zone.north,
      _ => null,
    };
