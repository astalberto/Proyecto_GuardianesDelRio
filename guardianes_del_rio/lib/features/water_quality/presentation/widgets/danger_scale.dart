import 'package:flutter/material.dart';

import '../../../../core/domain/entities/flood_alert.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/flood_alert_widgets.dart';

/// "Peligro alto", "Peligro moderado" o "Sin crecida prevista": las palabras
/// del chip del carrusel, de la escala y de "Los ríos hoy" en Inicio.
String dangerTitle(FloodLevel? level) => switch (level) {
  null => 'Sin crecida prevista',
  final level => capitalized(floodDanger(level)),
};

/// El tono de cada nivel: los del chip y del umbral del gráfico. En verde
/// nunca, porque que el modelo no vea una crecida no quiere decir que el río
/// sea seguro (E-09).
Color dangerColor(FloodLevel? level) => switch (level) {
  null => AppColors.teal,
  FloodLevel.watch => AppColors.warning,
  FloodLevel.warning => AppColors.threshold,
};

/// Qué tan peligroso está un tramo, en tres pasos: sin crecida prevista,
/// vigilancia y alerta (enmienda E-09, ADR-0040). Los pasos se llenan como un
/// medidor y el texto dice cuál es: el color solo lo acompaña (§12).
class DangerScale extends StatelessWidget {
  const DangerScale({super.key, required this.level});

  /// El nivel que alcanza el máximo previsto; `null` si no llega a ninguno.
  final FloodLevel? level;

  @override
  Widget build(BuildContext context) {
    final level = this.level;
    final step = switch (level) {
      null => 1,
      FloodLevel.watch => 2,
      FloodLevel.warning => 3,
    };
    final color = dangerColor(level);
    final text = switch (level) {
      null => dangerTitle(null),
      final level =>
        '${dangerTitle(level)} · ${floodLevelName(level).toLowerCase()}',
    };
    return Semantics(
      container: true,
      label: 'Nivel de peligro: $text, $step de 3',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                for (var index = 1; index <= 3; index++) ...[
                  if (index > 1) const SizedBox(width: AppSpace.xxs),
                  Expanded(
                    child: Container(
                      height: 8,
                      decoration: BoxDecoration(
                        color: index <= step ? color : AppColors.border,
                        borderRadius: AppRadius.brPill,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: AppSpace.xs),
            Text(text, style: AppText.label.copyWith(color: color)),
          ],
        ),
      ),
    );
  }
}
