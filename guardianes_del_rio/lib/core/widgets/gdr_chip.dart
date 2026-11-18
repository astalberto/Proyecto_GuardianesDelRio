import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

enum GdrChipVariant { info, reward, success, warning, onDark, locked, surface }

/// Chip o etiqueta del estándar (§8.6). El estado siempre va en texto, no solo
/// en color (§12).
class GdrChip extends StatelessWidget {
  const GdrChip(
    this.label, {
    super.key,
    this.variant = GdrChipVariant.info,
    this.icon,
    this.semanticLabel,
  });

  final String label;
  final GdrChipVariant variant;
  final IconData? icon;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (variant) {
      GdrChipVariant.info => (AppColors.tint, AppColors.navy),
      GdrChipVariant.reward => (AppColors.lime, AppColors.navyDeep),
      GdrChipVariant.success => (
        AppColors.successBackground,
        AppColors.success,
      ),
      GdrChipVariant.warning => (
        AppColors.warningBackground,
        AppColors.warning,
      ),
      GdrChipVariant.onDark => (AppColors.onNavySurface, AppColors.onDark),
      GdrChipVariant.locked => (AppColors.lockedBackground, AppColors.locked),
      GdrChipVariant.surface => (AppColors.surface, AppColors.navy),
    };
    final icon = this.icon;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadius.brPill,
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(icon == null ? 10 : 8, 5, 10, 5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 13, color: foreground),
              const SizedBox(width: AppSpace.xxs),
            ],
            Flexible(
              child: Text(
                label,
                semanticsLabel: semanticLabel,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppText.chip.copyWith(color: foreground),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
