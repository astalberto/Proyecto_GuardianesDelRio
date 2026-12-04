import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Barra de progreso del estándar (§8.8): alto 7, teal sobre claro y lima sobre
/// oscuro. Siempre se acompaña de una etiqueta en texto; [semanticLabel] la
/// repite para el lector de pantalla.
class GdrProgressBar extends StatelessWidget {
  const GdrProgressBar({
    super.key,
    required this.value,
    required this.semanticLabel,
    this.onDark = false,
  });

  /// De 0 a 1.
  final double value;
  final String semanticLabel;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final clamped = value.clamp(0.0, 1.0);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: semanticLabel,
      value: '${(clamped * 100).round()} %',
      child: ClipRRect(
        borderRadius: AppRadius.brPill,
        child: SizedBox(
          height: 7,
          child: ColoredBox(
            color: onDark ? AppColors.onNavySurface : AppColors.border,
            child: Align(
              alignment: Alignment.centerLeft,
              child: AnimatedFractionallySizedBox(
                duration: reduceMotion ? Duration.zero : AppMotion.standard,
                curve: AppMotion.easeOut,
                widthFactor: clamped,
                heightFactor: 1,
                child: ColoredBox(
                  color: onDark ? AppColors.lime : AppColors.teal,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Variante por pasos discretos (§8.8), para preguntas de una trivia.
class GdrSegmentedProgress extends StatelessWidget {
  const GdrSegmentedProgress({
    super.key,
    required this.total,
    required this.completed,
    required this.semanticLabel,
  });

  final int total;
  final int completed;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    // El segmento que se completa cambia de color con un fundido corto: es
    // la confirmación del avance. Sin animación con "reducir movimiento".
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppMotion.fast;
    return Semantics(
      label: semanticLabel,
      child: ExcludeSemantics(
        child: Row(
          children: [
            for (var i = 0; i < total; i++) ...[
              if (i > 0) const SizedBox(width: AppSpace.xxs),
              Expanded(
                child: AnimatedContainer(
                  duration: duration,
                  curve: AppMotion.easeOut,
                  height: 7,
                  decoration: BoxDecoration(
                    color: i < completed ? AppColors.teal : AppColors.border,
                    borderRadius: AppRadius.brPill,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
