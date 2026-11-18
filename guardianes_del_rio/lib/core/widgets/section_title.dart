import 'package:flutter/material.dart';

/// Encabezado de sección dentro de una pantalla, con su chip de conteo
/// opcional ("3 disponibles"), como en el patrón Listado / Hub (estándar §9).
///
/// El chip es el de Material hasta que existan los chips del sistema de diseño
/// (F0.2).
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.count});

  final String title;
  final String? count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final count = this.count;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          if (count != null)
            Chip(
              label: Text(count),
              visualDensity: VisualDensity.compact,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
        ],
      ),
    );
  }
}
