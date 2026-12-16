import 'package:flutter/material.dart';

import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_card.dart';
import '../../../../core/widgets/gdr_chip.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/gdr_nav_list.dart';
import '../../domain/entities/game.dart';
import 'game_widgets.dart';

/// Un reto como fila de la lista de su sección (enmienda E-11): el título y,
/// debajo, qué tipo de reto es, su dificultad y cuántas Gotas XP da.
GdrNavItem gameNavItem({
  required GameActivity activity,
  required VoidCallback onTap,
  int? rewardPoints,
}) {
  final difficulty = activity.difficulty;
  final reward = rewardPoints;
  // El tipo solo si agrega algo: "Sopa de letras" no se repite.
  final type =
      activity.title.toLowerCase().contains(activity.type.label.toLowerCase())
      ? null
      : activity.type.label;
  final parts = <InlineSpan>[
    if (type != null) TextSpan(text: type),
    if (difficulty != null)
      // La dificultad en palabras y con el tono de su estado (§3.3).
      TextSpan(
        text: difficulty.label,
        style: AppText.label.copyWith(
          color: difficulty == GameDifficulty.easy
              ? AppColors.success
              : AppColors.warning,
        ),
      ),
    if (reward != null && reward > 0)
      TextSpan(
        text: formatReward(reward),
        style: AppText.label.copyWith(color: AppColors.navy),
      ),
  ];
  return GdrNavItem(
    label: activity.title,
    icon: activityTypeIcon(activity.type),
    onTap: onTap,
    detail: parts.isEmpty
        ? null
        : Text.rich(
            TextSpan(
              children: [
                for (final (index, part) in parts.indexed) ...[
                  if (index > 0) const TextSpan(text: '  ·  '),
                  part,
                ],
              ],
            ),
            semanticsLabel: [
              ?type,
              if (difficulty != null)
                'Dificultad ${difficulty.label.toLowerCase()}',
              if (reward != null && reward > 0) formatReward(reward),
            ].join('. '),
          ),
  );
}

/// Tarjeta héroe del reto destacado (patrón Hub, estándar §9).
class FeaturedGameCard extends StatelessWidget {
  const FeaturedGameCard({
    super.key,
    required this.activity,
    required this.onPlay,
    this.rewardPoints,
  });

  final GameActivity activity;
  final VoidCallback onPlay;
  final int? rewardPoints;

  @override
  Widget build(BuildContext context) {
    final reward = rewardPoints;
    final description = activity.description;
    return GdrCard.hero(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GdrIconBadge(
                icon: activityTypeIcon(activity.type),
                size: 48,
                background: AppColors.lime,
                foreground: AppColors.navyDeep,
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Text(
                  'RETO DESTACADO',
                  style: AppText.overline.copyWith(color: AppColors.lime),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          Semantics(
            header: true,
            child: Text(
              activity.title,
              style: AppText.titleFeature.copyWith(color: AppColors.onDark),
            ),
          ),
          if (description != null) ...[
            const SizedBox(height: AppSpace.xxs),
            Text(
              description,
              style: AppText.bodyLead.copyWith(color: AppColors.onDarkMuted),
            ),
          ],
          const SizedBox(height: AppSpace.md),
          Wrap(
            spacing: AppSpace.xs,
            runSpacing: AppSpace.xs,
            children: [
              GdrChip(activity.type.label, variant: GdrChipVariant.onDark),
              if (reward != null && reward > 0)
                GdrChip(formatReward(reward), variant: GdrChipVariant.reward),
            ],
          ),
          const SizedBox(height: AppSpace.block),
          GdrButton(label: 'Jugar', arrow: true, onPressed: onPlay),
        ],
      ),
    );
  }
}

/// Pantalla de la actividad: la trivia tiene su propia ruta.
String gameActivityLocation(GameActivity activity) => switch (activity.config) {
  TriviaConfig(:final lessonId) => AppRoutes.trivia(lessonId),
  _ => AppRoutes.game(activity.id),
};
