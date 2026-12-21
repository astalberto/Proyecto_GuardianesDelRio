import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/core_providers.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_card.dart';
import '../../../../core/widgets/gdr_progress_bar.dart';
import '../../../../core/widgets/section_title.dart';
import '../../domain/entities/explore_section.dart';
import '../viewmodels/explore_viewmodel.dart';

/// "Sigue aprendiendo" en Inicio (enmienda E-14): una sección con su título,
/// cuántas lecciones terminó la persona de todas y el botón a Lecciones. La
/// pone el router en Inicio, así `home` no importa `learning` (regla 4).
///
/// No propone una lección en particular: el progreso solo cuenta cuántas se
/// terminaron, no cuáles (desviación 92), y podría sugerir una ya hecha.
class KeepLearningCard extends ConsumerWidget {
  const KeepLearningCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Mientras cargan las lecciones, o si fallan, la tarjeta sigue llevando a
    // Lecciones, que ya sabe mostrar el error.
    final total = ref.watch(
      exploreViewModelProvider.select(
        (sections) => switch (sections.value) {
          final sections? => lessonCount(sections),
          null => null,
        },
      ),
    );
    final completed = ref.watch(
      playerProgressProvider.select((value) => value.value?.lessonsCompleted),
    );
    final progress = switch ((total, completed)) {
      // El progreso del servidor puede contar una lección que ya no está.
      (final total?, final completed?) when total > 0 => (
        done: completed.clamp(0, total),
        total: total,
      ),
      _ => null,
    };
    final message = switch (progress) {
      null =>
        'Lecciones cortas sobre los ríos de Loja. Cada una suma Gotas XP.',
      (done: 0, total: _) =>
        'Empieza por la que quieras: cada una suma Gotas XP.',
      (:final done, :final total) when done == total =>
        'Terminaste todas. Puedes repasarlas cuando quieras.',
      (:final done, :final total) when total - done == 1 =>
        'Te queda 1 lección.',
      (:final done, :final total) => 'Te quedan ${total - done} lecciones.',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle('Sigue aprendiendo'),
        GdrCard.compact(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (progress case (:final done, :final total)) ...[
                Row(
                  children: [
                    Expanded(
                      child: Text('Lecciones terminadas', style: AppText.label),
                    ),
                    const SizedBox(width: AppSpace.xs),
                    Text(
                      '$done de $total',
                      style: AppText.label.copyWith(color: AppColors.teal),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                GdrProgressBar(
                  value: done / total,
                  semanticLabel: '$done de $total lecciones terminadas',
                ),
                const SizedBox(height: AppSpace.xs),
              ],
              Text(message, style: AppText.helper),
              const SizedBox(height: AppSpace.md),
              GdrButton.secondary(
                label: 'Ver las lecciones',
                onPressed: () => context.go(AppRoutes.explore),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
