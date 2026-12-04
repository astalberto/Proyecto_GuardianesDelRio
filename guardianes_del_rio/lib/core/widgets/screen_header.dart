import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'gdr_pressable.dart';

/// Encabezado de pantalla interna (estándar §8.3), en su orden fijo: enlace de
/// regreso, sobretítulo, título y descripción.
///
/// Las raíces de pestaña (Inicio, Mapa, Jugar, Perfil) no llevan enlace de
/// regreso.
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

  /// Nombre de la pantalla padre: se muestra junto a una flecha y lleva a
  /// [backLocation], el mismo destino que el botón "atrás" del sistema.
  final String? backLabel;
  final String? backLocation;

  /// Área táctil mínima del estándar (§12).
  static const _minTarget = 44.0;

  @override
  Widget build(BuildContext context) {
    final (backLabel, backLocation, description) = (
      this.backLabel,
      this.backLocation,
      this.description,
    );
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          overline.toUpperCase(),
          semanticsLabel: overline,
          style: AppText.overline,
        ),
        const SizedBox(height: 7),
        Semantics(header: true, child: Text(title, style: AppText.titlePage)),
        if (description != null) ...[
          const SizedBox(height: 7),
          Text(description, style: AppText.bodyLead),
        ],
      ],
    );
    if (backLabel == null || backLocation == null) return body;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _BackLink(label: backLabel, location: backLocation),
        body,
      ],
    );
  }
}

/// Regreso jerárquico (§13): flecha en un círculo y el nombre del padre, del
/// tamaño de un botón y con un área táctil de 44 (enmienda E-05).
class _BackLink extends StatelessWidget {
  const _BackLink({required this.label, required this.location});

  final String label;
  final String location;

  @override
  Widget build(BuildContext context) {
    // Nodo propio: el lector de pantalla lo anuncia como un botón aparte y
    // no lo mezcla con el sobretítulo.
    return Semantics(
      container: true,
      child: GdrPressable(
        onTap: () => context.go(location),
        semanticLabel: 'Volver a $label',
        borderRadius: AppRadius.brPill,
        child: ExcludeSemantics(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: ScreenHeader._minTarget,
              minWidth: ScreenHeader._minTarget,
            ),
            child: Padding(
              // El círculo arranca en el margen, alineado con el título; el
              // aire a la derecha completa la píldora del resaltado.
              padding: const EdgeInsets.only(right: AppSpace.md),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Blanco con la línea de borde, como los filtros sin
                  // elegir: sobre el fondo de la página se ve como un botón.
                  ExcludeSemantics(
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        shape: BoxShape.circle,
                        border: AppBorders.standard,
                      ),
                      child: const Icon(
                        AppIcons.back,
                        size: 18,
                        color: AppColors.teal,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpace.xs),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.linkBack,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
