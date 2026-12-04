/// Nivel de una alerta de crecida (ADR-0031). Se muestra siempre con texto,
/// nunca solo con color (estándar §12).
enum FloodLevel {
  /// El caudal pronosticado alcanza el de una crecida de cada 2 años.
  watch,

  /// El caudal pronosticado alcanza el de una crecida de cada 5 años.
  warning,
}

/// Una alerta de `alerts/{id}`: la crea el backend con el pronóstico de
/// caudal de GEOGLOWS. Es un pronóstico de un modelo, no una medición ni una
/// alerta oficial, y no lleva ningún dato personal.
final class FloodAlert {
  const FloodAlert({
    required this.id,
    required this.riverId,
    required this.label,
    required this.level,
    required this.peakFlow,
    required this.peakAt,
    required this.createdAt,
    required this.expiresAt,
    this.sectorIds = const [],
    this.sectorNames = const [],
    this.active = false,
  });

  final String id;
  final String riverId;

  /// Tramo en palabras: "río Malacatos (centro)".
  final String label;
  final FloodLevel level;

  /// Caudal pronosticado en el pico, en m³/s.
  final double peakFlow;
  final DateTime peakAt;
  final DateTime createdAt;

  /// Hasta cuándo sigue vigente (12 horas después del pico).
  final DateTime expiresAt;
  final List<String> sectorIds;

  /// Nombres de los sectores, para mostrarlos; los pone el use case.
  final List<String> sectorNames;

  /// Si sigue vigente; lo calcula el use case con su reloj.
  final bool active;

  bool isActiveAt(DateTime now) => expiresAt.isAfter(now);

  /// La alerta lista para mostrar: con los nombres de sus sectores y si sigue
  /// vigente a la hora [now].
  FloodAlert annotated(List<String> names, DateTime now) => FloodAlert(
    id: id,
    riverId: riverId,
    label: label,
    level: level,
    peakFlow: peakFlow,
    peakAt: peakAt,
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
