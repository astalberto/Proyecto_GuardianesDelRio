import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/gdr_pressable.dart';
import '../../domain/entities/explore_section.dart';
import '../../domain/entities/lesson.dart';

/// Todas las lecciones en una tabla (enmienda E-14): una cabecera con las
/// columnas, una fila de grupo por zona, de sur a norte, y una fila por
/// lección con su número en el recorrido, el título, el sector y la
/// dificultad alineada a la derecha. Toda la fila abre la lección.
class LessonTable extends StatelessWidget {
  const LessonTable({super.key, required this.sections, required this.onOpen});

  final List<ExploreSection> sections;

  /// Recibe el ID de la lección tocada.
  final ValueChanged<String> onOpen;

  /// Ancho de la columna del número, antes de escalar con el texto.
  static const _numberWidth = 20.0;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final numberWidth = scaler.scale(_numberWidth);
    // La línea entre filas empieza donde empieza el título.
    final textInset = AppSpace.lg + numberWidth + AppSpace.md;
    var number = 0;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.brXl,
        border: AppBorders.standard,
      ),
      child: ClipRRect(
        // Recorta las bandas y el resaltado a las esquinas de la tarjeta.
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.xl - 1)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _HeaderRow(numberWidth: numberWidth),
            for (final section in sections) ...[
              _GroupRow(section),
              for (final (index, item) in section.lessons.indexed) ...[
                if (index > 0)
                  Padding(
                    padding: EdgeInsets.only(left: textInset),
                    child: const SizedBox(
                      height: 1,
                      child: ColoredBox(color: AppColors.border),
                    ),
                  ),
                _LessonRow(
                  number: ++number,
                  item: item,
                  numberWidth: numberWidth,
                  onTap: () => onOpen(item.lesson.id),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

/// Los nombres de las columnas. El lector de pantalla no los lee: cada fila
/// ya dice su número, su sector y su dificultad.
class _HeaderRow extends StatelessWidget {
  const _HeaderRow({required this.numberWidth});

  final double numberWidth;

  @override
  Widget build(BuildContext context) {
    final style = AppText.overline.copyWith(color: AppColors.textMuted);
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.lg,
          AppSpace.md,
          AppSpace.lg,
          AppSpace.sm,
        ),
        child: Row(
          children: [
            SizedBox(
              width: numberWidth,
              child: Text('N.º', style: style, textAlign: TextAlign.end),
            ),
            const SizedBox(width: AppSpace.md),
            Expanded(child: Text('LECCIÓN', style: style)),
            const SizedBox(width: AppSpace.sm),
            Text('DIFICULTAD', style: style),
            // Sobre el chevron de las filas: así "Dificultad" termina donde
            // terminan sus valores.
            const SizedBox(width: AppSpace.xxs + _LessonRow.chevronSize),
          ],
        ),
      ),
    );
  }
}

/// La banda de una zona: su nombre y cuántas lecciones tiene.
class _GroupRow extends StatelessWidget {
  const _GroupRow(this.section);

  final ExploreSection section;

  @override
  Widget build(BuildContext context) {
    final title = section.zone?.label ?? 'Toda la ciudad';
    final count = section.lessons.length;
    final countLabel = count == 1 ? '1 lección' : '$count lecciones';
    return Semantics(
      header: true,
      label: '$title, $countLabel',
      child: ExcludeSemantics(
        child: ColoredBox(
          color: AppColors.tint,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.lg,
              vertical: AppSpace.xs,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: AppText.label.copyWith(color: AppColors.navy),
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                Text(countLabel, style: AppText.helper),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LessonRow extends StatelessWidget {
  const _LessonRow({
    required this.number,
    required this.item,
    required this.numberWidth,
    required this.onTap,
  });

  static const chevronSize = 16.0;

  final int number;
  final ExploreLesson item;
  final double numberWidth;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final lesson = item.lesson;
    final sector = item.sectorName;
    final difficulty = difficultyLabel(lesson.difficulty);
    return GdrPressable(
      onTap: onTap,
      // La fila no se encoge dentro de la tabla: el resaltado basta.
      pressedScale: 1,
      borderRadius: BorderRadius.zero,
      // Se lee en una frase: "Lección 3: El río Malacatos y el parque La
      // Tebaida. Sector La Tebaida. Dificultad fácil."
      semanticLabel: [
        'Lección $number: ${lesson.title}',
        if (sector != null) 'Sector $sector',
        'Dificultad ${difficulty.toLowerCase()}',
      ].map(_sentence).join(' '),
      child: ExcludeSemantics(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.lg,
              vertical: AppSpace.md,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: numberWidth,
                  child: Text(
                    '$number',
                    style: AppText.button.copyWith(color: AppColors.teal),
                    textAlign: TextAlign.end,
                  ),
                ),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lesson.title,
                        style: AppText.button.copyWith(color: AppColors.navy),
                      ),
                      if (sector != null) ...[
                        const SizedBox(height: 2),
                        Text(sector, style: AppText.helper),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                // La dificultad en palabras y con el tono de su estado
                // (§3.3, §12): nunca solo con color.
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Text(
                    difficulty,
                    style: AppText.label.copyWith(
                      color: lesson.difficulty == Difficulty.easy
                          ? AppColors.success
                          : AppColors.warning,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpace.xxs),
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(
                    AppIcons.chevronRight,
                    size: chevronSize,
                    color: AppColors.teal,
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

/// Cierra una frase con punto, salvo que ya termine en "?", "!" o ".".
String _sentence(String text) =>
    RegExp(r'[.?!]$').hasMatch(text) ? text : '$text.';

/// Dificultad en palabras: el estado nunca se comunica solo con color
/// (estándar §12).
String difficultyLabel(Difficulty difficulty) => switch (difficulty) {
  Difficulty.easy => 'Fácil',
  Difficulty.medium => 'Media',
  Difficulty.hard => 'Difícil',
};
