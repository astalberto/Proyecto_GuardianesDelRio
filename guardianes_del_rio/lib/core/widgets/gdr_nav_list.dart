import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'gdr_common.dart';
import 'gdr_pressable.dart';

/// Un destino de [GdrNavList].
final class GdrNavItem {
  const GdrNavItem({
    required this.label,
    required this.icon,
    this.onTap,
    this.detail,
    this.iconBackground = AppColors.tint,
    this.iconColor = AppColors.navy,
    this.semanticLabel,
  });

  final String label;
  final IconData icon;

  /// `null`: la fila no lleva a ningún lado (algo ya cumplido) y no muestra
  /// el chevron.
  final VoidCallback? onTap;

  /// Una línea debajo del nombre con lo que hay que saber antes de entrar: el
  /// estado, el avance o la dificultad (enmienda E-11).
  final Widget? detail;

  /// El círculo del ícono: `tint` por defecto, lima si ya se logró y el
  /// fondo del estado si avisa de algo (§11).
  final Color iconBackground;
  final Color iconColor;

  /// La fila en una frase para el lector de pantalla, si el texto visible no
  /// se lee bien en voz alta (por ejemplo, "m³/s").
  final String? semanticLabel;
}

/// Lista de destinos en una sola tarjeta compacta (§8.4): una fila por
/// destino, con su ícono en círculo (§7.1), el nombre y un chevron, separadas
/// por la línea de borde (§6.2).
///
/// Es para varios accesos a otras pantallas seguidos: en vez de una pila de
/// botones secundarios iguales, que pesan lo mismo que una acción, se leen
/// como una lista. Las acciones (guardar, cerrar sesión) siguen siendo
/// botones. Con un detalle por fila (E-11) también sirve para listas largas
/// de lo mismo, como las lecciones o los retos: cada uno ocupa una fila en
/// vez de una tarjeta.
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
    final detail = item.detail;
    final semanticLabel = item.semanticLabel;
    Widget row = ConstrainedBox(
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
              background: item.iconBackground,
              foreground: item.iconColor,
            ),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.label,
                    style: AppText.button.copyWith(color: AppColors.navy),
                  ),
                  if (detail != null) ...[
                    const SizedBox(height: AppSpace.xxs),
                    DefaultTextStyle.merge(
                      style: AppText.helper,
                      child: detail,
                    ),
                  ],
                ],
              ),
            ),
            if (item.onTap != null) ...[
              const SizedBox(width: AppSpace.xs),
              const ExcludeSemantics(
                child: Icon(
                  AppIcons.chevronRight,
                  size: 18,
                  color: AppColors.teal,
                ),
              ),
            ],
          ],
        ),
      ),
    );
    if (semanticLabel != null) row = ExcludeSemantics(child: row);
    final onTap = item.onTap;
    // Sin destino no es un botón: el lector de pantalla lo lee como texto.
    if (onTap == null) {
      return Semantics(
        container: true,
        label: semanticLabel,
        child: MergeSemantics(child: row),
      );
    }
    return GdrPressable(
      onTap: onTap,
      // La fila no se encoge dentro de la tarjeta: el resaltado basta.
      pressedScale: 1,
      borderRadius: BorderRadius.zero,
      semanticLabel: semanticLabel,
      child: row,
    );
  }
}
