import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'gdr_pressable.dart';

enum GdrCardVariant {
  /// Blanca con borde y sombra: tarjeta principal.
  standard,

  /// Navy: una sola por pantalla, para lo más importante (§3.4).
  hero,

  /// Blanca con borde y sin sombra: retículas y listas.
  compact,

  /// Blanca con borde teal sobre tinte: elemento elegido o propio.
  highlighted,

  /// Superficie suave sin borde, para datos o avisos dentro del contenido.
  soft,
}

/// Tarjetas del estándar (§8.4). Si recibe [onTap], toda la tarjeta es una
/// sola acción para el dedo y para el lector de pantalla.
class GdrCard extends StatelessWidget {
  const GdrCard({
    super.key,
    required this.child,
    this.variant = GdrCardVariant.standard,
    this.onTap,
    this.padding,
    this.semanticLabel,
  });

  const GdrCard.hero({
    super.key,
    required this.child,
    this.onTap,
    this.padding,
    this.semanticLabel,
  }) : variant = GdrCardVariant.hero;

  const GdrCard.compact({
    super.key,
    required this.child,
    this.onTap,
    this.padding,
    this.semanticLabel,
  }) : variant = GdrCardVariant.compact;

  final Widget child;
  final GdrCardVariant variant;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;
  final String? semanticLabel;

  BoxDecoration get _decoration => switch (variant) {
    GdrCardVariant.standard => BoxDecoration(
      color: AppColors.surface,
      borderRadius: AppRadius.brXl,
      border: AppBorders.standard,
      boxShadow: AppShadow.card,
    ),
    GdrCardVariant.hero => const BoxDecoration(
      color: AppColors.navy,
      borderRadius: AppRadius.brXl,
      boxShadow: AppShadow.card,
    ),
    GdrCardVariant.compact => BoxDecoration(
      color: AppColors.surface,
      borderRadius: AppRadius.brXl,
      border: AppBorders.standard,
    ),
    GdrCardVariant.highlighted => BoxDecoration(
      color: AppColors.tint,
      borderRadius: AppRadius.brXl,
      border: AppBorders.selected,
    ),
    GdrCardVariant.soft => const BoxDecoration(
      color: AppColors.tint,
      borderRadius: AppRadius.brLg,
    ),
  };

  EdgeInsetsGeometry get _padding => switch (variant) {
    GdrCardVariant.standard ||
    GdrCardVariant.hero => const EdgeInsets.all(AppSpace.xl),
    _ => const EdgeInsets.all(AppSpace.lg),
  };

  @override
  Widget build(BuildContext context) {
    final content = Padding(padding: padding ?? _padding, child: child);
    if (onTap == null) {
      return DecoratedBox(decoration: _decoration, child: content);
    }
    return MergeSemantics(
      child: GdrPressable(
        onTap: onTap,
        decoration: _decoration,
        semanticLabel: semanticLabel,
        child: content,
      ),
    );
  }
}
