import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'gdr_pressable.dart';

/// Navegación inferior del estándar (§8.2 y enmiendas E-03 y E-07): Inicio ·
/// Mapa · [Reportar] · Retos · Perfil. Reportar es el botón lima del centro:
/// la acción principal de la app (ADR-0026 y ADR-0036). Mientras no existan
/// los tótems (D1), ocupa el lugar de Escanear.
class GdrBottomBar extends StatelessWidget {
  const GdrBottomBar({
    super.key,
    required this.currentIndex,
    required this.onSelected,
  });

  /// Sección activa: 0 Inicio, 1 Mapa, 2 Reportar, 3 Retos, 4 Perfil.
  final int currentIndex;
  final ValueChanged<int> onSelected;

  /// Índice de Reportar, el botón del centro.
  static const reportIndex = 2;

  static const _destinations = [
    (icon: AppIcons.home, label: 'Inicio'),
    (icon: AppIcons.map, label: 'Mapa'),
    (icon: AppIcons.report, label: 'Reportar'),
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
                _ReportButton(
                  selected: currentIndex == reportIndex,
                  onTap: () => onSelected(reportIndex),
                ),
                _item(3),
                _item(4),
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

/// Reportar: el botón lima del centro, con su nombre debajo para que se lea
/// qué hace. Activo, lleva un borde navy (el estado no depende solo del
/// color, estándar §12).
class _ReportButton extends StatelessWidget {
  const _ReportButton({required this.selected, required this.onTap});

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.xs),
      child: GdrPressable(
        onTap: onTap,
        selected: selected,
        pressedScale: 0.96,
        semanticLabel: 'Reportar',
        borderRadius: AppRadius.brMd,
        // El lector de pantalla dice "Reportar" una vez, no también la
        // etiqueta de abajo.
        child: ExcludeSemantics(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Transform.translate(
                offset: const Offset(0, -6),
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.lime,
                    shape: BoxShape.circle,
                    boxShadow: AppShadow.card,
                    border: selected
                        ? Border.all(color: AppColors.navy, width: 2)
                        : null,
                  ),
                  child: const Icon(
                    AppIcons.report,
                    size: 24,
                    color: AppColors.navy,
                  ),
                ),
              ),
              Transform.translate(
                offset: const Offset(0, -4),
                child: Text(
                  'Reportar',
                  maxLines: 1,
                  style: (selected ? AppText.navActive : AppText.nav).copyWith(
                    color: AppColors.navy,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
