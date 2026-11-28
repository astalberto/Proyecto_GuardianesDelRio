import 'package:flutter/material.dart';

import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_card.dart';
import '../../../../core/widgets/gdr_chip.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../domain/entities/game.dart';
import 'game_widgets.dart';

/// Tarjeta compacta de un juego que ya se puede jugar (retícula del Hub,
/// estándar §9): tipo, título, dificultad y recompensa.
class PlayableGameCard extends StatelessWidget {
  const PlayableGameCard({
    super.key,
    required this.activity,
    required this.onTap,
    this.rewardPoints,
  });

  final GameActivity activity;
  final VoidCallback onTap;

  /// Gotas XP que da terminarla, según las reglas del backend (D6).
  final int? rewardPoints;

  @override
  Widget build(BuildContext context) {
    final reward = rewardPoints;
    final description = activity.description;
    final difficulty = activity.difficulty;
    return GdrCard.compact(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GdrIconBadge(icon: activityTypeIcon(activity.type), size: 40),
          const SizedBox(height: AppSpace.sm),
          Text(activity.title, style: AppText.titleTile),
          // El tipo solo si agrega algo: "Sopa de letras" no se repite.
          if (!activity.title.toLowerCase().contains(
            activity.type.label.toLowerCase(),
          ))
            Text(
              activity.type.label,
              style: AppText.helper.copyWith(color: AppColors.textMuted),
            ),
          if (description != null) ...[
            const SizedBox(height: AppSpace.xxs),
            Text(description, style: AppText.body),
          ],
          const SizedBox(height: AppSpace.sm),
          Wrap(
            spacing: AppSpace.xs,
            runSpacing: AppSpace.xs,
            children: [
              if (difficulty != null)
                GdrChip(
                  difficulty.label,
                  variant: difficulty == GameDifficulty.easy
                      ? GdrChipVariant.success
                      : GdrChipVariant.warning,
                  semanticLabel: 'Dificultad ${difficulty.label.toLowerCase()}',
                ),
              if (reward != null && reward > 0)
                GdrChip(formatReward(reward), variant: GdrChipVariant.reward),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          Text(
            'Jugar →',
            semanticsLabel: 'Jugar',
            style: AppText.label.copyWith(color: AppColors.teal),
          ),
        ],
      ),
    );
  }
}

/// Tarjeta héroe del juego destacado (patrón Hub, estándar §9).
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
                  'MINIJUEGO DESTACADO',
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
              const GdrChip(
                'Sin tiempo límite',
                variant: GdrChipVariant.onDark,
              ),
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

/// Tarjeta compacta de un juego que todavía no se puede jugar: lo dice en
/// texto y abre su pantalla.
class ComingSoonGameCard extends StatelessWidget {
  const ComingSoonGameCard({
    super.key,
    required this.activity,
    required this.onTap,
  });

  final GameActivity activity;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final description = activity.description;
    return GdrCard.compact(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const GdrChip(
            'Próximamente',
            variant: GdrChipVariant.locked,
            icon: AppIcons.lock,
          ),
          const SizedBox(height: AppSpace.sm),
          Text(activity.title, style: AppText.titleTile),
          if (description != null) ...[
            const SizedBox(height: AppSpace.xxs),
            Text(description, style: AppText.body),
          ],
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
