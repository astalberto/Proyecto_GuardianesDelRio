import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/gdr_card.dart';
import '../../../../core/widgets/gdr_chip.dart';
import '../../domain/entities/lesson.dart';

/// Tarjeta de una lección en Explora (tarjeta compacta, estándar §8.4).
class LessonCard extends StatelessWidget {
  const LessonCard({super.key, required this.lesson, required this.onTap});

  final LessonSummary lesson;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GdrCard.compact(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpace.xs,
            runSpacing: AppSpace.xs,
            children: [
              GdrChip(
                difficultyLabel(lesson.difficulty),
                variant: lesson.difficulty == Difficulty.easy
                    ? GdrChipVariant.success
                    : GdrChipVariant.warning,
              ),
              const GdrChip('Lección', icon: AppIcons.book),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          Text(lesson.title, style: AppText.titleTile),
          const SizedBox(height: AppSpace.sm),
          Text(
            'Empezar →',
            semanticsLabel: 'Empezar',
            style: AppText.label.copyWith(color: AppColors.teal),
          ),
        ],
      ),
    );
  }
}

/// Dificultad en palabras: el estado nunca se comunica solo con color
/// (estándar §12).
String difficultyLabel(Difficulty difficulty) => switch (difficulty) {
  Difficulty.easy => 'Fácil',
  Difficulty.medium => 'Media',
  Difficulty.hard => 'Difícil',
};
