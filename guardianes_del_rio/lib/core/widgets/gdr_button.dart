import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'gdr_pressable.dart';

enum GdrButtonVariant { primary, secondary, onDark }

/// Botón del estándar (§8.5): alto 50, píldora y ancho completo. Hay un solo
/// primario por bloque; si se apilan dos, el primario va arriba.
class GdrButton extends StatelessWidget {
  const GdrButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = GdrButtonVariant.primary,
    this.icon,
    this.arrow = false,
  });

  const GdrButton.secondary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.arrow = false,
  }) : variant = GdrButtonVariant.secondary;

  final String label;
  final VoidCallback? onPressed;
  final GdrButtonVariant variant;
  final IconData? icon;

  /// Muestra `→`: el botón lleva a otra pantalla (§8.5).
  final bool arrow;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final (background, foreground, border) = switch (variant) {
      _ when !enabled => (
        AppColors.border,
        AppColors.textMuted,
        AppColors.border,
      ),
      GdrButtonVariant.primary => (
        AppColors.lime,
        AppColors.navy,
        AppColors.lime,
      ),
      GdrButtonVariant.secondary => (
        AppColors.surface,
        AppColors.navy,
        AppColors.border,
      ),
      GdrButtonVariant.onDark => (
        AppColors.onNavySurface,
        AppColors.onDark,
        AppColors.onNavySurface,
      ),
    };
    final icon = this.icon;
    return GdrPressable(
      onTap: onPressed,
      pressedScale: 0.97,
      borderRadius: AppRadius.brPill,
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadius.brPill,
        border: Border.all(color: border),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 50),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: AppSpace.sm,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20, color: foreground),
                const SizedBox(width: AppSpace.xs),
              ],
              Flexible(
                child: Text(
                  arrow ? '$label →' : label,
                  semanticsLabel: label,
                  textAlign: TextAlign.center,
                  style: AppText.button.copyWith(color: foreground),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Acción terciaria en texto ("Jugar →", "Ya tengo cuenta escolar"), con área
/// táctil de 44 (§12).
class GdrTextLink extends StatelessWidget {
  const GdrTextLink({
    super.key,
    required this.label,
    required this.onPressed,
    this.arrow = false,
    this.color = AppColors.teal,
    this.alignment = MainAxisAlignment.start,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool arrow;
  final Color color;
  final MainAxisAlignment alignment;

  @override
  Widget build(BuildContext context) {
    return GdrPressable(
      onTap: onPressed,
      borderRadius: AppRadius.brMd,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
        child: Row(
          mainAxisAlignment: alignment,
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                arrow ? '$label →' : label,
                semanticsLabel: label,
                style: AppText.label.copyWith(color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
