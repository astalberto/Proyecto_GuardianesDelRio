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

  /// Nombres de los sectores, para mostrarlos; los pone el use case.
  final List<String> sectorNames;

  /// Si sigue vigente; lo calcula el use case con su reloj.
  final bool active;

  bool get isOfficial => source == FloodAlertSource.official;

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

/// Si el teléfono recibe los avisos de crecida.
final class FloodAlertSettings {
  const FloodAlertSettings({required this.supported, required this.enabled});

  /// `false` en la web de desarrollo y en el modo local sin Firebase: ahí no
  /// hay push, pero las alertas recientes se pueden mirar igual.
  final bool supported;
  final bool enabled;
}

/// Resultado de pedir los avisos.
enum AlertSubscriptionResult {
  enabled,
  disabled,
  permissionDenied,
  unavailable,
}
