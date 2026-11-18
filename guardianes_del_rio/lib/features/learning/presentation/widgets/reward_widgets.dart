import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/core_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/gdr_card.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../domain/entities/reward_summary.dart';

/// Tarjeta héroe del patrón Resultado / Confirmación (estándar §9): medallón
/// lima, las Gotas XP ganadas en lima y el resumen. Si no se ganó nada (todo
/// era repetido) lo explica sin regañar.
class RewardHeroCard extends StatelessWidget {
  const RewardHeroCard({
    super.key,
    required this.rewards,
    required this.headline,
    required this.detail,
    required this.noPointsMessage,
  });

  final RewardSummary rewards;
  final String headline;
  final String detail;

  /// Se muestra cuando la partida no sumó Gotas XP (por ejemplo, repetida).
  final String noPointsMessage;

  @override
  Widget build(BuildContext context) {
    final earned = rewards.earned;
    return GdrCard.hero(
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
            const GdrIconBadge(
              icon: AppIcons.trophy,
              size: 64,
              background: AppColors.lime,
            ),
            const SizedBox(height: AppSpace.md),
            Semantics(
              header: true,
              child: Text(
                headline,
                textAlign: TextAlign.center,
                style: AppText.titleFeature.copyWith(color: AppColors.onDark),
              ),
            ),
            const SizedBox(height: AppSpace.xs),
            if (earned > 0)
              Semantics(
                label: '${formatReward(earned)} ganadas',
                child: ExcludeSemantics(
                  child: Text.rich(
                    textAlign: TextAlign.center,
                    TextSpan(
                      text: '+${formatThousands(earned)}',
                      style: AppText.display.copyWith(color: AppColors.lime),
                      children: [
                        TextSpan(
                          text: '  Gotas XP',
                          style: AppText.unit.copyWith(
                            color: AppColors.onDarkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              Text(
                noPointsMessage,
                textAlign: TextAlign.center,
                style: AppText.body.copyWith(color: AppColors.onDarkMuted),
              ),
            const SizedBox(height: AppSpace.xs),
            Text(
              detail,
              textAlign: TextAlign.center,
              style: AppText.bodyLead.copyWith(color: AppColors.onDarkMuted),
            ),
          ],
        ),
      ),
    );
  }
}

/// Comparación antes / ahora del saldo (patrón Resultado, estándar §9).
class PointsComparison extends StatelessWidget {
  const PointsComparison(this.rewards, {super.key});

  final RewardSummary rewards;

  @override
  Widget build(BuildContext context) {
    final (before, after) = (rewards.pointsBefore, rewards.pointsAfter);
    if (before == null || after == null) return const SizedBox.shrink();
    return GdrRow(
      children: [
        GdrMetric(
          value: formatThousands(before),
          unit: 'XP',
          label: 'Gotas XP antes',
        ),
        GdrMetric(
          value: formatThousands(after),
          unit: 'XP',
          label: 'Gotas XP ahora',
        ),
      ],
    );
  }
}

/// Insignias nuevas y misiones cumplidas en esta partida. Los nombres salen
/// del progreso que publica el backend.
class AchievementsCard extends ConsumerWidget {
  const AchievementsCard(this.rewards, {super.key});

  final RewardSummary rewards;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(playerProgressProvider).value;
    if (progress == null ||
        (rewards.newBadgeIds.isEmpty && rewards.completedMissionIds.isEmpty)) {
      return const SizedBox.shrink();
    }
    final badges = [
      for (final badge in progress.badges)
        if (rewards.newBadgeIds.contains(badge.id)) badge,
    ];
    final missions = [
      for (final mission in progress.missions)
        if (rewards.completedMissionIds.contains(mission.id)) mission,
    ];
    return GdrCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text('Logros de esta partida', style: AppText.titleTile),
          ),
          for (final badge in badges)
            _AchievementRow(
              icon: AppIcons.byName(badge.iconName),
              title: 'Nueva insignia: ${badge.name}',
              detail: badge.description,
            ),
          for (final mission in missions)
            _AchievementRow(
              icon: AppIcons.target,
              title: 'Misión cumplida: ${mission.title}',
              detail: formatReward(mission.rewardPoints),
            ),
        ],
      ),
    );
  }
}

class _AchievementRow extends StatelessWidget {
  const _AchievementRow({
    required this.icon,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.md),
      child: MergeSemantics(
        child: Row(
          children: [
            GdrIconBadge(icon: icon, size: 40, background: AppColors.lime),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.label),
                  Text(detail, style: AppText.helper),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
