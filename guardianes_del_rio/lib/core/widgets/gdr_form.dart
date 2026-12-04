import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'gdr_pressable.dart';

// Campos de formulario del estándar (§8.9).

/// Etiqueta de campo: 12 ExtraBold navy, con `*` si es obligatorio u
/// "· Opcional" si no lo es.
class GdrFieldLabel extends StatelessWidget {
  const GdrFieldLabel(this.text, {super.key, this.required = true, this.help});

  final String text;
  final bool required;
  final String? help;

  @override
  Widget build(BuildContext context) {
    final help = this.help;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          label: required ? '$text, obligatorio' : '$text, opcional',
          child: ExcludeSemantics(
            child: Text.rich(
              TextSpan(
                text: text,
                style: AppText.label,
                children: [
                  TextSpan(
                    text: required ? ' *' : ' · Opcional',
                    style: AppText.label.copyWith(
                      color: required ? AppColors.teal : AppColors.textMuted,
                      fontWeight: required ? FontWeight.w800 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (help != null) ...[
          const SizedBox(height: 2),
          Text(help, style: AppText.helper),
        ],
        const SizedBox(height: AppSpace.xs),
      ],
    );
  }
}

/// Decoración del campo de texto: fondo blanco, borde, radio md, padding 14.
InputDecoration gdrInputDecoration({String? hint}) {
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: AppRadius.brMd,
        borderSide: BorderSide(color: color, width: width),
      );
  return InputDecoration(
    hintText: hint,
    hintStyle: AppText.body,
    filled: true,
    fillColor: AppColors.surface,
    contentPadding: const EdgeInsets.all(AppSpace.lg),
    border: border(AppColors.border),
    enabledBorder: border(AppColors.border),
    focusedBorder: border(AppColors.teal, 1.5),
    counterStyle: AppText.helper,
  );
}

/// Opción seleccionable en forma de píldora, con ícono opcional. Elegida:
/// tinte, borde teal y check (el estado no va solo en color, §12).
class GdrChoicePill extends StatelessWidget {
  const GdrChoicePill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final icon = this.icon;
    return GdrPressable(
      onTap: onTap,
      selected: selected,
      borderRadius: AppRadius.brPill,
      semanticLabel: label,
      decoration: BoxDecoration(
        color: selected ? AppColors.tint : AppColors.surface,
        borderRadius: AppRadius.brPill,
        border: Border.all(
          color: selected ? AppColors.teal : AppColors.border,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: ExcludeSemantics(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.lg,
              vertical: AppSpace.xs,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (selected)
                  const Icon(AppIcons.check, size: 16, color: AppColors.teal)
                else if (icon != null)
                  Icon(icon, size: 16, color: AppColors.navy),
                if (selected || icon != null)
                  const SizedBox(width: AppSpace.xs),
                Flexible(
                  child: Text(
                    label,
                    style: AppText.label.copyWith(
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Casilla de 20 × 20, radio xs, marcada en teal con check blanco. Toda la
/// fila es tocable (44 de alto).
class GdrCheckbox extends StatelessWidget {
  const GdrCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: value,
      label: label,
      child: ExcludeSemantics(
        child: GdrPressable(
          onTap: () => onChanged(!value),
          borderRadius: AppRadius.brMd,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : AppMotion.fast,
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: value ? AppColors.teal : AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                    border: Border.all(
                      color: value ? AppColors.teal : AppColors.textMuted,
                      width: 1.5,
                    ),
                  ),
                  child: value
                      ? const Icon(
                          AppIcons.check,
                          size: 14,
                          color: AppColors.onDark,
                        )
                      : null,
                ),
                const SizedBox(width: AppSpace.sm),
                Expanded(
                  child: Text(
                    label,
                    style: AppText.body.copyWith(color: AppColors.textBody),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Zona de carga (§8.9): tinte, borde discontinuo teal, radio lg y contenido
/// centrado.
class GdrUploadZone extends StatelessWidget {
  const GdrUploadZone({
    super.key,
    required this.icon,
    required this.title,
    required this.helper,
    this.action,
  });

  final IconData icon;
  final String title;
  final String helper;

  /// Botones debajo del texto, p. ej. "Tomar foto".
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: CustomPaint(
        painter: const _DashedBorderPainter(),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpace.xxxl),
          decoration: const BoxDecoration(
            color: AppColors.tint,
            borderRadius: AppRadius.brLg,
          ),
          child: Column(
            children: [
              Icon(icon, size: 28, color: AppColors.teal),
              const SizedBox(height: AppSpace.xs),
              Text(title, textAlign: TextAlign.center, style: AppText.label),
              const SizedBox(height: 2),
              Text(helper, textAlign: TextAlign.center, style: AppText.helper),
              if (action case final action?) ...[
                const SizedBox(height: AppSpace.md),
                action,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.teal
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          const Radius.circular(AppRadius.lg),
        ),
      );
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + 6), paint);
        distance += 11;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) => false;
}
