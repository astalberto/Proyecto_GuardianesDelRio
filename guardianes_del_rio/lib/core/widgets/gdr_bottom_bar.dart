import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'gdr_pressable.dart';

/// Navegación inferior del estándar (§8.2 y enmienda E-03): Inicio · Mapa ·
/// [Escanear] · Retos · Perfil. Escanear es un botón lima que nunca queda
/// activo.
class GdrBottomBar extends StatelessWidget {
  const GdrBottomBar({
    super.key,
    required this.currentIndex,
    required this.onSelected,
    required this.onScan,
  });

  /// Sección activa: 0 Inicio, 1 Mapa, 2 Jugar, 3 Perfil.
  final int currentIndex;
  final ValueChanged<int> onSelected;
  final VoidCallback onScan;

  static const _destinations = [
    (icon: AppIcons.home, label: 'Inicio'),
    (icon: AppIcons.map, label: 'Mapa'),
    (icon: AppIcons.play, label: 'Retos'),
    (icon: AppIcons.profile, label: 'Perfil'),
  ];

  Widget _item(int index) => Expanded(
    child: _BarItem(
      icon: _destinations[index].icon,
      label: _destinations[index].label,
      selected: currentIndex == index,
      onTap: () => onSelected(index),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.2,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _item(0),
                _item(1),
                _ScanButton(onTap: onScan),
                _item(2),
                _item(3),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BarItem extends StatelessWidget {
  const _BarItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // El cambio de pestaña es muy frecuente: solo un fundido corto del fondo
    // y del color (≤ 150 ms), sin movimiento, y nada con "reducir
    // movimiento". El peso de la etiqueta sigue marcando el activo sin color.
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppMotion.press;
    return GdrPressable(
      onTap: onTap,
      selected: selected,
      pressedScale: 0.96,
      borderRadius: AppRadius.brMd,
      child: AnimatedContainer(
        duration: duration,
        curve: AppMotion.easeOut,
        constraints: const BoxConstraints(minHeight: 50),
        decoration: BoxDecoration(
          color: selected ? AppColors.tint : AppColors.tint.withAlpha(0),
          borderRadius: AppRadius.brMd,
        ),
        child: TweenAnimationBuilder<Color?>(
          tween: ColorTween(
            end: selected ? AppColors.navy : AppColors.textMuted,
          ),
          duration: duration,
          curve: AppMotion.easeOut,
          builder: (context, color, _) => Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 22, color: color),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                style: (selected ? AppText.navActive : AppText.nav).copyWith(
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScanButton extends StatelessWidget {
  const _ScanButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.xs),
      child: Transform.translate(
        offset: const Offset(0, -6),
        child: SizedBox.square(
          dimension: 52,
          child: GdrPressable(
            onTap: onTap,
            pressedScale: 0.96,
            semanticLabel: 'Escanear',
            borderRadius: AppRadius.brPill,
            decoration: const BoxDecoration(
              color: AppColors.lime,
              shape: BoxShape.circle,
              boxShadow: AppShadow.card,
            ),
            child: const Icon(AppIcons.scan, size: 24, color: AppColors.navy),
          ),
        ),
      ),
    );
  }
}
