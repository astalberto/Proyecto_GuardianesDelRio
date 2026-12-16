import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/core_providers.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/gdr_card.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/gdr_nav_list.dart';
import '../../../../core/widgets/gdr_progress_bar.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/explore_section.dart';
import '../viewmodels/explore_viewmodel.dart';
import '../widgets/lesson_row.dart';

/// Lecciones (antes Explora): el hub de lecciones, dentro de Inicio. Cada
/// lección tiene su trivia en la misma sección (ADR-0037).
class ExploreScreen extends ConsumerWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sections = ref.watch(exploreViewModelProvider);
    // Cuántas lecciones distintas terminó (ADR-0041); sin progreso (un
    // invitado con cuenta del servidor) no se muestra el avance.
    final completed = ref.watch(
      playerProgressProvider.select((value) => value.value?.lessonsCompleted),
    );
    return GdrScreen(
      children: [
        const ScreenHeader(
          backLabel: 'Inicio',
          backLocation: AppRoutes.home,
          overline: 'Aprende',
          title: 'Lecciones',
          description:
              'Lecciones cortas para conocer los ríos de Loja y aprender a '
              'cuidarlos, de sur a norte, como corre el agua. Cada una te da '
              'Gotas XP.',
        ),
        AsyncValueView(
          value: sections,
          onRetry: () => ref.invalidate(exploreViewModelProvider),
          exitLabel: 'Volver a Inicio',
          exitLocation: AppRoutes.home,
          data: (sections) => sections.isEmpty
              ? const EmptyView(
                  title: 'Pronto habrá lecciones',
                  message:
                      'Estamos preparando nuevas historias del río para ti.',
                  actionLabel: 'Volver a Inicio',
                  actionLocation: AppRoutes.home,
                )
              : _LessonSections(sections, completed: completed),
        ),
        const InfoBox(
          title: 'Contenido del periódico del taller',
          message:
              'Las lecciones cuentan lo que documentó el Taller de proyectos '
              'urbano arquitectónicos II sobre los ríos de Loja.',
        ),
      ],
    );
  }
}

/// El avance arriba y una sección por zona, de sur a norte, y al final las
/// de toda la ciudad.
class _LessonSections extends StatelessWidget {
  const _LessonSections(this.sections, {this.completed});

  final List<ExploreSection> sections;

  /// Lecciones distintas terminadas; `null` si no hay progreso.
  final int? completed;

  @override
  Widget build(BuildContext context) {
    final completed = this.completed;
    final total = sections.fold(
      0,
      (sum, section) => sum + section.lessons.length,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (completed != null && total > 0) ...[
          // El progreso del servidor puede contar una lección que ya no está.
          _LessonProgress(done: completed.clamp(0, total), total: total),
          const SizedBox(height: AppSpace.block),
        ],
        for (final (index, section) in sections.indexed) ...[
          if (index > 0) const SizedBox(height: AppSpace.block),
          _LessonSection(section),
        ],
      ],
    );
  }
}

/// "Tu avance": cuántas lecciones terminaste de todas, con su barra (§8.8).
class _LessonProgress extends StatelessWidget {
  const _LessonProgress({required this.done, required this.total});

  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final label = '$done de $total';
    final left = total - done;
    return GdrCard.compact(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Tu avance', style: AppText.label)),
              const SizedBox(width: AppSpace.xs),
              Text(label, style: AppText.label.copyWith(color: AppColors.teal)),
            ],
          ),
          const SizedBox(height: 6),
          GdrProgressBar(
            value: done / total,
            semanticLabel: '$label lecciones terminadas',
          ),
          const SizedBox(height: AppSpace.xs),
          Text(switch (left) {
            0 =>
              'Terminaste todas las lecciones. Puedes repasarlas cuando '
                  'quieras.',
            _ when done == 0 =>
              'Empieza por la que quieras: cada una suma Gotas XP.',
            1 => 'Te falta 1 lección.',
            _ => 'Te faltan $left lecciones.',
          }, style: AppText.helper),
        ],
      ),
    );
  }
}

/// Las lecciones de una zona en una sola tarjeta, una por fila (E-11).
class _LessonSection extends StatelessWidget {
  const _LessonSection(this.section);

  final ExploreSection section;

  @override
  Widget build(BuildContext context) {
    final count = section.lessons.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          section.zone?.label ?? 'Toda la ciudad',
          count: count == 1 ? '1 lección' : '$count lecciones',
        ),
        GdrNavList(
          items: [
            for (final item in section.lessons)
              lessonNavItem(
                lesson: item.lesson,
                sectorName: item.sectorName,
                onTap: () => context.go(AppRoutes.lesson(item.lesson.id)),
              ),
          ],
        ),
      ],
    );
  }
}
