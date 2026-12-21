import 'package:flutter/material.dart';

import '../domain/entities/player_progress.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'gdr_card.dart';
import 'gdr_common.dart';
import 'gdr_nav_list.dart';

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
    final (background, foreground, status) = _look(badge);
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

/// Los colores y el estado en texto de una insignia.
(Color, Color, String) _look(BadgeStatus badge) => switch (badge.state) {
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

/// Una insignia como fila de lista (E-12), para el resumen de Perfil: el mismo
/// medallón y el mismo estado en texto que [BadgeTile], en menos alto. No
/// lleva a ningún lado; el álbum completo se abre aparte.
GdrNavItem badgeNavItem(BadgeStatus badge) {
  final (background, foreground, status) = _look(badge);
  return GdrNavItem(
    label: badge.name,
    icon: badge.isUnlocked || badge.state == BadgeState.inProgress
        ? AppIcons.byName(badge.iconName)
        : AppIcons.lock,
    iconBackground: background,
    iconColor: foreground,
    detail: Text(
      status,
      style: AppText.label.copyWith(
        color: badge.isUnlocked ? AppColors.success : AppColors.textMuted,
      ),
    ),
    semanticLabel: '${badge.name}. $status',
  );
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
