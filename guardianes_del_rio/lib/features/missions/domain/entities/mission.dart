import '../../../../core/domain/events/progress_event.dart';

enum MissionKind { daily, weekly, special, cleanup }

/// Qué cuenta para cumplir la misión: [count] eventos de [eventType]
/// (opcionalmente sobre un contenido concreto, [refId]). El cumplimiento lo
/// evalúa el backend con los eventos; el cliente no escribe estado de misión.
final class MissionGoal {
  const MissionGoal({required this.eventType, required this.count, this.refId})
    : assert(count > 0);

  final ProgressEventType eventType;
  final int count;
  final String? refId;
}

/// Reto que combina contenido (DATA_MODEL.md, Mission).
final class Mission {
  Mission({
    required this.id,
    required this.title,
    required this.description,
    required this.kind,
    required this.goal,
    required this.rewardPoints,
    required this.startsAt,
    required this.endsAt,
  }) : assert(endsAt.isAfter(startsAt), 'La misión termina después de empezar');

  final String id;
  final String title;
  final String description;
  final MissionKind kind;
  final MissionGoal goal;

  /// Gotas XP anunciadas en la tarjeta. Solo informativo: las otorga el backend.
  final int rewardPoints;

  /// Vigencia: [startsAt] incluido, [endsAt] excluido.
  final DateTime startsAt;
  final DateTime endsAt;

  bool isActiveAt(DateTime moment) =>
      !moment.isBefore(startsAt) && moment.isBefore(endsAt);
}
