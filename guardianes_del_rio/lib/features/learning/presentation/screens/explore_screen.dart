import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/lesson.dart';
import '../viewmodels/explore_viewmodel.dart';
import '../widgets/lesson_card.dart';

/// Explora (Historia y Eco-Datos): el hub de lecciones, dentro de Inicio.
class ExploreScreen extends ConsumerWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lessons = ref.watch(exploreViewModelProvider);
    return GdrScreen(
      children: [
        const ScreenHeader(
          backLabel: 'Inicio',
          backLocation: AppRoutes.home,
          overline: 'Historia y Eco-Datos',
          title: 'Explora',
          description:
              'Lecciones cortas para conocer los ríos de Loja y aprender a '
              'cuidarlos. Cada una te da Gotas XP.',
        ),
        AsyncValueView(
          value: lessons,
          onRetry: () => ref.invalidate(exploreViewModelProvider),
          exitLabel: 'Volver a Inicio',
          exitLocation: AppRoutes.home,
          data: (lessons) => lessons.isEmpty
              ? const EmptyView(
                  title: 'Pronto habrá lecciones',
                  message:
                      'Estamos preparando nuevas historias del río para ti.',
                  actionLabel: 'Volver a Inicio',
                  actionLocation: AppRoutes.home,
                )
              : _LessonList(lessons),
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

class _LessonList extends StatelessWidget {
  const _LessonList(this.lessons);

  final List<LessonSummary> lessons;

  @override
  Widget build(BuildContext context) {
    final count = lessons.length;
    return Column(
      children: [
        SectionTitle(
          'Lecciones',
          count: count == 1 ? '1 disponible' : '$count disponibles',
        ),
        for (final (index, lesson) in lessons.indexed) ...[
          if (index > 0) const SizedBox(height: AppSpace.md),
          LessonCard(
            lesson: lesson,
            onTap: () => context.go(AppRoutes.lesson(lesson.id)),
          ),
        ],
      ],
    );
  }
}
