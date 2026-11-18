import 'package:flutter/material.dart';

import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/gdr_card.dart';
import '../../../../core/widgets/gdr_chip.dart';
import '../../domain/entities/game.dart';

/// Tarjeta de una trivia que ya se puede jugar.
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
    return GdrCard.compact(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpace.xs,
            runSpacing: AppSpace.xs,
            children: [
              const GdrChip('Trivia'),
              if (reward != null && reward > 0)
                GdrChip(formatReward(reward), variant: GdrChipVariant.reward),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          Text(activity.title, style: AppText.titleTile),
          if (description != null) ...[
            const SizedBox(height: AppSpace.xxs),
            Text(description, style: AppText.body),
          ],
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

/// Tarjeta compacta de un minijuego que todavía no se puede jugar (fase 2 en
/// RF-06): lo dice en texto y abre su pantalla de "próximamente".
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
