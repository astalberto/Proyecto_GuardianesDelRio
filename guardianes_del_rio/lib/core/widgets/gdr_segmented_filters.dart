import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'gdr_pressable.dart';

final class GdrFilterOption<T> {
  const GdrFilterOption(this.value, this.label, {this.icon});

  final T value;
  final String label;
  final IconData? icon;
}

/// Filtros en píldora (§8.7): fila desplazable; la opción activa va en lima con
/// un punto, así no depende solo del color.
class GdrSegmentedFilters<T> extends StatelessWidget {
  const GdrSegmentedFilters({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpace.screen),
  });

  final List<GdrFilterOption<T>> options;
  final T selected;
  final ValueChanged<T> onSelected;
  final EdgeInsetsGeometry padding;

  /// Ancho del desvanecido del borde final.
  static const _fade = AppSpace.xxxl;

  @override
  Widget build(BuildContext context) {
    // Si las píldoras no caben, la que queda en el borde se desvanece en vez
    // de cortarse en seco: se lee como "desliza para ver más". Al final hay
    // aire para que la última salga entera del desvanecido.
    final resolved = padding.resolve(Directionality.of(context));
    final scrollPadding = resolved.right < _fade
        ? resolved.copyWith(right: _fade)
        : resolved;
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) => LinearGradient(
        colors: [AppColors.navy, AppColors.navy, AppColors.navy.withAlpha(0)],
        stops: [0, bounds.width > _fade ? 1 - _fade / bounds.width : 0, 1],
      ).createShader(bounds),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: scrollPadding,
        child: Row(
          children: [
            for (final (index, option) in options.indexed) ...[
              if (index > 0) const SizedBox(width: AppSpace.xs),
              _FilterPill(
                option: option,
                selected: option.value == selected,
                onTap: () => onSelected(option.value),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FilterPill<T> extends StatelessWidget {
  const _FilterPill({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final GdrFilterOption<T> option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final icon = option.icon;
    return GdrPressable(
      onTap: onTap,
      selected: selected,
      pressedScale: 0.96,
      borderRadius: AppRadius.brPill,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Center(
          widthFactor: 1,
          child: AnimatedContainer(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : AppMotion.fast,
            curve: AppMotion.easeOut,
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
            decoration: BoxDecoration(
              color: selected ? AppColors.lime : AppColors.surface,
              borderRadius: AppRadius.brPill,
              border: Border.all(
                color: selected ? AppColors.lime : AppColors.border,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (selected) ...[
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: AppColors.navyDeep,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                ] else if (icon != null) ...[
                  Icon(icon, size: 14, color: AppColors.navy),
                  const SizedBox(width: 6),
                ],
                Text(
                  option.label,
                  style: AppText.chip.copyWith(
                    fontSize: 12,
                    color: selected ? AppColors.navyDeep : AppColors.navy,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
