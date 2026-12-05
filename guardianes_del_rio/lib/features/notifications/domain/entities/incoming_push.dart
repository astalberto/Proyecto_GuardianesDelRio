/// De qué trata un aviso push, según su `data.type` (API_CONTRACTS).
enum PushKind {
  /// `flood_alert`: alerta de crecida; lleva a "Qué hacer" en Eco-Datos.
  floodAlert,

  /// `report_status`: cambió el estado de un reporte propio (ADR-0034).
  reportStatus,

  /// Cualquier otro: se muestra sin acción.
  other;

  static PushKind fromType(String? type) => switch (type) {
    'flood_alert' => floodAlert,
    'report_status' => reportStatus,
    _ => other,
  };
}

/// Un aviso push que llegó al teléfono. Solo lo que la app muestra: el
/// título, el texto y de qué trata.
final class IncomingPush {
  const IncomingPush({required this.kind, this.title, this.body});

  final PushKind kind;
  final String? title;
  final String? body;
}
