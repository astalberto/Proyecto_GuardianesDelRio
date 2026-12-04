import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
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

  /// Alto de la fila del enlace en el diseño.
  static const _backRowHeight = 36.0;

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
    // El enlace ocupa su fila de 36, como en el diseño, pero su área táctil
    // llega a 44: los 8 que faltan bajan sobre el sobretítulo, que no se
    // toca. Así el encabezado no se mueve y el enlace se acierta con el
    // pulgar. Va último en el Stack para recibir el toque primero, y con
    // claves de orden para que el lector de pantalla lo lea antes.
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: _backRowHeight),
            child: Semantics(
              container: true,
              sortKey: const OrdinalSortKey(1),
              child: body,
            ),
          ),
          Positioned(
            left: 0,
            top: 0,
            right: 0,
            child: Align(
              alignment: Alignment.topLeft,
              child: Semantics(
                container: true,
                sortKey: const OrdinalSortKey(0),
                child: GdrPressable(
                  onTap: () => context.go(backLocation),
                  borderRadius: AppRadius.brMd,
                  child: SizedBox(
                    height: _minTarget,
                    child: Align(
                      alignment: Alignment.topLeft,
                      widthFactor: 1,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: _backRowHeight,
                          minWidth: _minTarget,
                        ),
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
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
