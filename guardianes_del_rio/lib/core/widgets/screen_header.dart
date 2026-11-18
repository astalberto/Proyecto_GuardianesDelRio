import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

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

  /// Nombre de la pantalla padre: se muestra como `← {backLabel}` y lleva a
  /// [backLocation], el mismo destino que el botón "atrás" del sistema.
  final String? backLabel;
  final String? backLocation;

  @override
  Widget build(BuildContext context) {
    final (backLabel, backLocation, description) = (
      this.backLabel,
      this.backLocation,
      this.description,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (backLabel != null && backLocation != null)
          Align(
            alignment: Alignment.centerLeft,
            child: GdrPressable(
              onTap: () => context.go(backLocation),
              borderRadius: AppRadius.brMd,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 36, minWidth: 44),
                child: Padding(
                  padding: const EdgeInsets.only(right: AppSpace.xs),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    widthFactor: 1,
                    child: Text(
                      '← $backLabel',
                      semanticsLabel: 'Volver a $backLabel',
                      style: AppText.linkBack,
                    ),
                  ),
                ),
              ),
            ),
          ),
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
  }
}
