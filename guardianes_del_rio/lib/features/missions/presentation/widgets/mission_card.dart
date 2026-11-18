import 'package:flutter/material.dart';

import '../../../../core/domain/events/progress_event.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/mission.dart';

/// Tarjeta de una misión. Si la misión lleva a un contenido de la app, toda
/// la tarjeta navega hacia él ([onTap]).
///
/// PROVISIONAL: `Card` y `Chip` de Material hasta que existan la tarjeta y el
/// chip de recompensa del sistema de diseño (F0.2).
class MissionCard extends StatelessWidget {
  const MissionCard({super.key, required this.mission, this.onTap});

  final Mission mission;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onTap = this.onTap;
    return MergeSemantics(
      child: Semantics(
        button: onTap != null,
        child: Card.outlined(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Chip(
                    label: Text(
                      '${missionKindLabel(mission.kind)} · '
                      '${formatReward(mission.rewardPoints)}',
                    ),
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    mission.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    mission.description,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  // Toda acción en el entorno físico lleva su aviso de
                  // seguridad (estándar §10, plan §2.1).
                  if (mission.kind == MissionKind.cleanup) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Icon(
                          Icons.health_and_safety_outlined,
                          size: 20,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Ve siempre con una persona adulta y quédate en '
                            'un lugar seguro, lejos del agua.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (onTap != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Empezar →',
                      semanticsLabel: 'Empezar',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: theme.colorScheme.secondary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String missionKindLabel(MissionKind kind) => switch (kind) {
  MissionKind.daily => 'Reto diario',
  MissionKind.weekly => 'Semanal',
  MissionKind.special => 'Especial',
  MissionKind.cleanup => 'Jornada de limpieza',
};

/// Pantalla donde se cumple la meta de la misión, o `null` si no hay una
/// pantalla concreta a la cual llevar.
String? missionDestination(Mission mission) {
  final refId = mission.goal.refId;
  return switch (mission.goal.eventType) {
    ProgressEventType.lessonCompleted =>
      refId == null ? AppRoutes.explore : AppRoutes.lesson(refId),
    ProgressEventType.quizCompleted =>
      refId == null ? AppRoutes.play : AppRoutes.trivia(refId),
    ProgressEventType.gameCompleted =>
      refId == null ? AppRoutes.play : AppRoutes.game(refId),
    ProgressEventType.questionAnswered => AppRoutes.play,
    ProgressEventType.reportApproved => AppRoutes.newReport,
    ProgressEventType.missionCompleted => null,
  };
}
