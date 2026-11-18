import 'package:flutter/material.dart';

import '../domain/entities/player_progress.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'gdr_card.dart';
import 'gdr_common.dart';

/// Insignia del álbum (estándar §8.12): medallón lima si está lograda, tinte
/// si va en progreso y gris con candado si está bloqueada. El estado siempre
/// va también en texto (§12). La usan Perfil y Premios e insignias.
class BadgeTile extends StatelessWidget {
  const BadgeTile(this.badge, {super.key, this.showDescription = false});

  final BadgeStatus badge;

  /// En el álbum completo se muestra cómo se gana.
  final bool showDescription;

  @override
  Widget build(BuildContext context) {
    final (background, foreground, status) = switch (badge.state) {
      BadgeState.unlocked => (AppColors.lime, AppColors.navy, '¡Lograda!'),
      BadgeState.inProgress => (
        AppColors.tint,
        AppColors.navy,
        '${badge.current} / ${badge.target} · En progreso',
      ),
      BadgeState.locked => (
        AppColors.lockedBackground,
        AppColors.locked,
        'Bloqueada',
      ),
      BadgeState.comingSoon => (
        AppColors.lockedBackground,
        AppColors.locked,
        'Próximamente',
      ),
    };
    return MergeSemantics(
      child: GdrCard.compact(
        child: Column(
          children: [
            GdrIconBadge(
              icon: badge.isUnlocked || badge.state == BadgeState.inProgress
                  ? AppIcons.byName(badge.iconName)
                  : AppIcons.lock,
              size: 48,
              background: background,
              foreground: foreground,
            ),
            const SizedBox(height: AppSpace.xs),
            Text(
              badge.name,
              textAlign: TextAlign.center,
              style: AppText.label.copyWith(fontSize: 13),
            ),
            const SizedBox(height: 2),
            Text(status, textAlign: TextAlign.center, style: AppText.helper),
            if (showDescription) ...[
              const SizedBox(height: AppSpace.xxs),
              Text(
                badge.description,
                textAlign: TextAlign.center,
                style: AppText.helper.copyWith(color: AppColors.textBody),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Retícula de 2 columnas de insignias (§8.12).
class BadgeGrid extends StatelessWidget {
  const BadgeGrid(this.badges, {super.key, this.showDescription = false});

  final List<BadgeStatus> badges;
  final bool showDescription;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < badges.length; i += 2) ...[
          if (i > 0) const SizedBox(height: AppSpace.sm),
          GdrRow(
            children: [
              BadgeTile(badges[i], showDescription: showDescription),
              if (i + 1 < badges.length)
                BadgeTile(badges[i + 1], showDescription: showDescription)
              else
                const SizedBox.shrink(),
            ],
          ),
        ],
      ],
    );
  }
}
