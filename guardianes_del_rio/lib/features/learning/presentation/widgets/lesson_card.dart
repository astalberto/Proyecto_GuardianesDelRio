import 'package:flutter/material.dart';

import '../../domain/entities/lesson.dart';

/// Tarjeta de una lección en Explora.
///
/// PROVISIONAL: `Card` y `Chip` de Material hasta que existan la tarjeta
/// compacta y los chips del sistema de diseño (F0.2).
class LessonCard extends StatelessWidget {
  const LessonCard({super.key, required this.lesson, required this.onTap});

  final LessonSummary lesson;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Card.outlined(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Chip(
                    label: Text(difficultyLabel(lesson.difficulty)),
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    lesson.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Empezar →',
                    semanticsLabel: 'Empezar',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.secondary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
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
