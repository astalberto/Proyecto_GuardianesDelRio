enum EventStatus {
  /// El evento se procesó y pudo otorgar Gotas XP.
  processed,

  /// Ya se había recibido: no vuelve a puntuar (idempotencia).
  duplicate,

  /// Sin conexión con la API: el evento quedó en la cola del teléfono y se
  /// enviará después. Todavía no otorgó nada (API_CONTRACTS.md §3.5).
  pending,

  /// Sin cuenta (invitado en el modo servidor): no se envía ni suma
  /// (ADR-0026, decisión 3).
  notCounted,
}

/// Respuesta a `POST /events` (API_CONTRACTS.md §3.4).
final class EventResult {
  EventResult({
    required this.status,
    required this.pointsAwarded,
    required this.totalPoints,
    required this.level,
    List<String> newBadgeIds = const [],
    List<String> completedMissionIds = const [],
  }) : newBadgeIds = List.unmodifiable(newBadgeIds),
       completedMissionIds = List.unmodifiable(completedMissionIds);

  final EventStatus status;
  final int pointsAwarded;
  final int totalPoints;
  final int level;
  final List<String> newBadgeIds;
  final List<String> completedMissionIds;
}
