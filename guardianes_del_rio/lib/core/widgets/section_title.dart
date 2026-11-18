import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'gdr_chip.dart';

/// Encabezado de sección dentro de una pantalla, con su chip de conteo
/// opcional ("3 disponibles"), como en el patrón Listado / Hub (estándar §9).
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.count, this.bottom = true});

  final String title;
  final String? count;

  /// Deja el espacio de 12 con lo que sigue.
  final bool bottom;

  @override
  Widget build(BuildContext context) {
    final count = this.count;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom ? AppSpace.md : 0),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(title, style: AppText.titleSection),
            ),
          ),
          if (count != null) ...[
            const SizedBox(width: AppSpace.xs),
            GdrChip(count),
          ],
        ],
      ),
    );
  }
}
