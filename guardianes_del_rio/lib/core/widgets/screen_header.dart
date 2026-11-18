import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Encabezado de pantalla interna (estándar §8.3), en su orden fijo: enlace de
/// regreso, sobretítulo, título y descripción.
///
/// Las raíces de pestaña (Inicio, Mapa, Jugar, Perfil) no llevan enlace de
/// regreso. Colores y tipografía salen del tema, así que adoptan los tokens del
/// estándar cuando exista `core/theme/` (F0.2).
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    super.key,
    required this.overline,
    required this.title,
    this.description,
    this.backLabel,
    this.backLocation,
  }) : assert(
         (backLabel == null) == (backLocation == null),
         'El enlace de regreso necesita texto y destino',
       );

  final String overline;
  final String title;
  final String? description;

  /// Nombre de la pantalla padre: se muestra como `← {backLabel}` y lleva a
  /// [backLocation], el mismo destino que el botón "atrás" del sistema.
  final String? backLabel;
  final String? backLocation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final textTheme = theme.textTheme;
    final (backLabel, backLocation, description) = (
      this.backLabel,
      this.backLocation,
      this.description,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (backLabel != null && backLocation != null)
          TextButton(
            style: TextButton.styleFrom(
              minimumSize: const Size(44, 44),
              padding: EdgeInsets.zero,
              foregroundColor: colors.secondary,
              textStyle: textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            onPressed: () => context.go(backLocation),
            child: Text('← $backLabel', semanticsLabel: 'Volver a $backLabel'),
          ),
        Text(
          overline.toUpperCase(),
          semanticsLabel: overline,
          style: textTheme.labelSmall?.copyWith(
            color: colors.secondary,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 7),
        Semantics(
          header: true,
          child: Text(
            title,
            style: textTheme.headlineSmall?.copyWith(
              color: colors.primary,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        if (description != null) ...[
          const SizedBox(height: 7),
          Text(
            description,
            style: textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }
}
