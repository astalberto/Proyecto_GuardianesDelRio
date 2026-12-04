import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'gdr_common.dart';
import 'gdr_pressable.dart';

/// Un destino de [GdrNavList].
final class GdrNavItem {
  const GdrNavItem({required this.label, required this.icon, this.onTap});

  final String label;
  final IconData icon;
  final VoidCallback? onTap;
}

/// Lista de destinos en una sola tarjeta compacta (§8.4): una fila por
/// destino, con su ícono en círculo (§7.1), el nombre y un chevron, separadas
/// por la línea de borde (§6.2).
///
/// Es para varios accesos a otras pantallas seguidos: en vez de una pila de
/// botones secundarios iguales, que pesan lo mismo que una acción, se leen
/// como una lista. Las acciones (guardar, cerrar sesión) siguen siendo
/// botones.
class GdrNavList extends StatelessWidget {
  const GdrNavList({super.key, required this.items});

  final List<GdrNavItem> items;

  /// Donde empieza el texto: la línea divisoria arranca ahí.
  static const _textInset = AppSpace.lg + _iconSize + AppSpace.md;
  static const _iconSize = 36.0;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.brXl,
        border: AppBorders.standard,
      ),
      child: ClipRRect(
        // Recorta el resaltado de la primera y la última fila a las esquinas
        // de la tarjeta (el borde de 1 queda por fuera).
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.xl - 1)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, item) in items.indexed) ...[
              if (index > 0)
                const Padding(
                  padding: EdgeInsets.only(left: _textInset),
                  child: SizedBox(
                    height: 1,
                    child: ColoredBox(color: AppColors.border),
                  ),
                ),
              _NavRow(item: item),
            ],
          ],
        ),
      ),
    );
  }
}

class _NavRow extends StatelessWidget {
  const _NavRow({required this.item});

  final GdrNavItem item;

  @override
  Widget build(BuildContext context) {
    return GdrPressable(
      onTap: item.onTap,
      // La fila no se encoge dentro de la tarjeta: el resaltado basta.
      pressedScale: 1,
      borderRadius: BorderRadius.zero,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.lg,
            vertical: AppSpace.sm,
          ),
          child: Row(
            children: [
              GdrIconBadge(
                icon: item.icon,
                size: GdrNavList._iconSize,
                iconSize: 18,
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Text(
                  item.label,
                  style: AppText.button.copyWith(color: AppColors.navy),
                ),
              ),
              const SizedBox(width: AppSpace.xs),
              const ExcludeSemantics(
                child: Icon(
                  AppIcons.chevronRight,
                  size: 18,
                  color: AppColors.teal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
