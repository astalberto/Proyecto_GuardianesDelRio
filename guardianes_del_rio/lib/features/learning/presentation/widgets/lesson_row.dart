import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/gdr_nav_list.dart';
import '../../domain/entities/lesson.dart';

/// Una lección como fila de la lista de su zona (enmienda E-11): el título y,
/// debajo, la dificultad y el sector del que habla, si es de uno.
GdrNavItem lessonNavItem({
  required LessonSummary lesson,
  required VoidCallback onTap,
  String? sectorName,
}) {
  final difficulty = difficultyLabel(lesson.difficulty);
  return GdrNavItem(
    label: lesson.title,
    icon: AppIcons.book,
    onTap: onTap,
    detail: Text.rich(
      TextSpan(
        children: [
          // La dificultad en palabras y con el tono de su estado (§3.3).
          TextSpan(
            text: difficulty,
            style: AppText.label.copyWith(
              color: lesson.difficulty == Difficulty.easy
                  ? AppColors.success
                  : AppColors.warning,
            ),
          ),
          if (sectorName != null) TextSpan(text: '  ·  $sectorName'),
        ],
      ),
      semanticsLabel: [
        'Dificultad ${difficulty.toLowerCase()}',
        if (sectorName != null) 'Sector $sectorName',
      ].join('. '),
    ),
  );
}

/// Dificultad en palabras: el estado nunca se comunica solo con color
/// (estándar §12).
String difficultyLabel(Difficulty difficulty) => switch (difficulty) {
  Difficulty.easy => 'Fácil',
  Difficulty.medium => 'Media',
  Difficulty.hard => 'Difícil',
};
