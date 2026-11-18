import 'package:flutter/material.dart';

import '../domain/entities/app_user.dart';
import '../domain/entities/player_progress.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../utils/formatters.dart';
import 'gdr_card.dart';
import 'gdr_chip.dart';
import 'gdr_common.dart';
import 'gdr_progress_bar.dart';

/// Tarjeta héroe con la identidad y el avance del jugador. Los números los
/// entrega el backend; aquí solo se muestran.
class PlayerHeroCard extends StatelessWidget {
  const PlayerHeroCard({
    super.key,
    required this.user,
    required this.progress,
    required this.title,
    required this.subtitle,
  });

  final AppUser user;
  final PlayerProgress progress;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final level = progress.level;
    final next = level.nextMinPoints;
    final points = progress.totalPoints;
    final streak = progress.streakDays;
    final levelFraction = next == null
        ? 1.0
        : (points - level.minPoints) / (next - level.minPoints);
    final amount = next == null
        ? formatThousands(points)
        : '${formatThousands(points)} / ${formatThousands(next)}';
    return GdrCard.hero(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const GdrIconBadge(
                icon: AppIcons.sprout,
                size: 56,
                background: AppColors.lime,
                foreground: AppColors.navy,
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: AppText.titleFeature.copyWith(
                          color: AppColors.onDark,
                          height: 1.2,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: AppText.body.copyWith(
                        color: AppColors.onDarkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          Wrap(
            spacing: AppSpace.xs,
            runSpacing: AppSpace.xs,
            children: [
              GdrChip(
                'Nivel ${level.number} · ${level.name}',
                variant: GdrChipVariant.reward,
              ),
              GdrChip(
                streak == 1 ? '1 día' : '$streak días',
                variant: GdrChipVariant.onDark,
                icon: AppIcons.streak,
                semanticLabel: streak == 1
                    ? 'Racha de 1 día'
                    : 'Racha de $streak días',
              ),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Gotas XP',
                  style: AppText.label.copyWith(color: AppColors.onDark),
                ),
              ),
              Text(
                amount,
                style: AppText.label.copyWith(
                  color: AppColors.onDarkMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          GdrProgressBar(
            value: levelFraction,
            onDark: true,
            semanticLabel: 'Avance hacia el siguiente nivel',
          ),
        ],
      ),
    );
  }
}
