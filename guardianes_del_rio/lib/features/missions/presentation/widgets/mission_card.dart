import 'package:flutter/material.dart';

import '../../../../core/domain/entities/player_progress.dart';
import '../../../../core/domain/events/progress_event.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/gdr_card.dart';
import '../../../../core/widgets/gdr_chip.dart';
import '../../../../core/widgets/gdr_nav_list.dart';
import '../../../../core/widgets/gdr_progress_bar.dart';

/// Tarjeta de una misión con su avance. Si la misión lleva a un contenido de
/// la app y no está cumplida, toda la tarjeta navega hacia él ([onTap]).
class MissionCard extends StatelessWidget {
  const MissionCard({
    super.key,
    required this.mission,
    required this.now,
    this.onTap,
  });

  final MissionStatus mission;

  /// Para el tiempo restante del reto diario.
  final DateTime now;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final progressLabel = missionProgressLabel(mission);
    final remaining = formatRemaining(mission.endsAt.difference(now));
    return GdrCard(
      variant: mission.completed
          ? GdrCardVariant.highlighted
          : GdrCardVariant.standard,
      onTap: mission.completed ? null : onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpace.xs,
            runSpacing: AppSpace.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              GdrChip(
                '${missionCadenceLabel(mission.cadence)} · '
                '${formatReward(mission.rewardPoints)}',
                variant: GdrChipVariant.reward,
              ),
              if (mission.cadence == MissionCadence.daily && !mission.completed)
                GdrChip('Termina en $remaining', icon: AppIcons.clock),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          Text(mission.title, style: AppText.titleCard),
          const SizedBox(height: AppSpace.xxs),
          Text(mission.description, style: AppText.body),
          const SizedBox(height: AppSpace.md),
          if (mission.completed)
            const GdrChip(
              '¡Misión cumplida!',
              variant: GdrChipVariant.success,
              icon: AppIcons.checkCircle,
            )
          else ...[
            Text(
              progressLabel,
              style: AppText.label.copyWith(color: AppColors.teal),
            ),
            const SizedBox(height: 6),
            GdrProgressBar(
              value: mission.current / mission.target,
              semanticLabel: progressLabel,
            ),
            if (onTap != null) ...[
              const SizedBox(height: AppSpace.md),
              Text(
                'Empezar →',
                semanticsLabel: 'Empezar',
                style: AppText.label.copyWith(color: AppColors.teal),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

/// Una misión especial como fila de su lista (enmienda E-11): el título, qué
/// hay que hacer y, debajo, el avance y la recompensa. Cumplida, el círculo
/// se pone lima con el check (§11) y la fila ya no lleva a ningún lado.
GdrNavItem missionNavItem(MissionStatus mission, {VoidCallback? onTap}) {
  final completed = mission.completed;
  final status = completed
      ? '¡Misión cumplida!'
      : missionProgressLabel(mission);
  final reward = formatReward(mission.rewardPoints);
  return GdrNavItem(
    label: mission.title,
    icon: completed ? AppIcons.checkCircle : AppIcons.target,
    iconBackground: completed ? AppColors.lime : AppColors.tint,
    iconColor: completed ? AppColors.navyDeep : AppColors.navy,
    onTap: completed ? null : onTap,
    detail: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(mission.description),
        const SizedBox(height: AppSpace.xxs),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: status,
                style: AppText.label.copyWith(
                  color: completed ? AppColors.success : AppColors.teal,
                ),
              ),
              const TextSpan(text: '  ·  '),
              TextSpan(
                text: reward,
                style: AppText.label.copyWith(color: AppColors.navy),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

String missionCadenceLabel(MissionCadence cadence) => switch (cadence) {
  MissionCadence.daily => 'Misión del día',
  MissionCadence.weekly => 'Semanal',
  MissionCadence.special => 'Especial',
};

/// "1 / 3 preguntas": la barra siempre lleva su etiqueta (§8.8).
String missionProgressLabel(MissionStatus mission) {
  final (one, many) = switch (mission.eventType) {
    ProgressEventType.questionAnswered => ('pregunta', 'preguntas'),
    ProgressEventType.lessonCompleted => ('lección', 'lecciones'),
    ProgressEventType.quizCompleted => ('trivia', 'trivias'),
    ProgressEventType.gameCompleted => ('juego', 'juegos'),
    ProgressEventType.dailyLogin => ('día', 'días'),
    ProgressEventType.contentViewed => ('ficha', 'fichas'),
    _ => ('completada', 'completadas'),
  };
  final noun = mission.target == 1 ? one : many;
  return '${mission.current} / ${mission.target} $noun';
}

/// Pantalla donde se cumple la meta de la misión, o `null` si no hay una
/// pantalla concreta a la cual llevar.
String? missionDestination(MissionStatus mission) {
  final refId = mission.refId;
  return switch (mission.eventType) {
    ProgressEventType.lessonCompleted =>
      refId == null ? AppRoutes.explore : AppRoutes.lesson(refId),
    ProgressEventType.quizCompleted =>
      refId == null ? AppRoutes.play : AppRoutes.trivia(refId),
    ProgressEventType.gameCompleted =>
      refId == null ? AppRoutes.play : AppRoutes.game(refId),
    ProgressEventType.questionAnswered => AppRoutes.play,
    ProgressEventType.reportApproved => AppRoutes.newReport,
    ProgressEventType.contentViewed => AppRoutes.map,
    ProgressEventType.dailyLogin => null,
    ProgressEventType.missionCompleted => null,
  };
}
