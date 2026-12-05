import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/explore_section.dart';
import '../viewmodels/explore_viewmodel.dart';
import '../widgets/lesson_card.dart';

/// Lecciones (antes Explora): el hub de lecciones, dentro de Inicio. Cada
/// lección tiene su trivia en la misma sección (ADR-0037).
class ExploreScreen extends ConsumerWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sections = ref.watch(exploreViewModelProvider);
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
              : _LessonSections(sections),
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

/// Una sección por zona, de sur a norte, y al final las de toda la ciudad.
class _LessonSections extends StatelessWidget {
  const _LessonSections(this.sections);

  final List<ExploreSection> sections;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, section) in sections.indexed) ...[
          if (index > 0) const SizedBox(height: AppSpace.block),
          _LessonSection(section),
        ],
      ],
    );
  }
}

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
        for (final (index, item) in section.lessons.indexed) ...[
          if (index > 0) const SizedBox(height: AppSpace.md),
          LessonCard(
            lesson: item.lesson,
            sectorName: item.sectorName,
            onTap: () => context.go(AppRoutes.lesson(item.lesson.id)),
          ),
        ],
      ],
    );
  }
}
