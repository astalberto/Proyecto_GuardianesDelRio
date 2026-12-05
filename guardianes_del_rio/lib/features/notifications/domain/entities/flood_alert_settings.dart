import '../../../../core/domain/entities/zone.dart';

/// Si el teléfono recibe los avisos de crecida.
final class FloodAlertSettings {
  const FloodAlertSettings({
    required this.supported,
    required this.enabled,
    this.zone,
  });

  /// `false` en la web de desarrollo y en el modo local sin Firebase: ahí no
  /// hay push, pero las alertas recientes se pueden mirar igual.
  final bool supported;
  final bool enabled;

  /// La zona elegida para los avisos; `null` es toda Loja.
  final Zone? zone;
}

/// Resultado de pedir los avisos.
enum AlertSubscriptionResult {
  enabled,
  disabled,
  permissionDenied,
  unavailable,
}
