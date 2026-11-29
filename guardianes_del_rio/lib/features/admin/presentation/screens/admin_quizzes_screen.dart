import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_card.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/admin_entities.dart';
import '../viewmodels/admin_viewmodels.dart';
import '../widgets/admin_widgets.dart';

/// Las preguntas del quiz de cada lección, con su respuesta correcta.
class AdminQuizzesScreen extends ConsumerWidget {
  const AdminQuizzesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GdrScreen(
      children: [
        const ScreenHeader(
          overline: 'Administración',
          title: 'Preguntas de los quizzes',
          backLabel: 'Panel',
          backLocation: AppRoutes.admin,
        ),
        AdminGate(
          builder: (context) => AsyncValueView(
            value: ref.watch(adminQuizzesViewModelProvider),
            onRetry: () => ref.invalidate(adminQuizzesViewModelProvider),
            data: (quizzes) => quizzes.isEmpty
                ? const EmptyView(title: 'No hay lecciones cargadas')
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final quiz in quizzes) ...[
                        SectionTitle(
                          quiz.title,
                          count: quiz.questions.length == 1
                              ? '1 pregunta'
                              : '${quiz.questions.length} preguntas',
                        ),
                        if (quiz.questions.isEmpty)
                          Text('Sin preguntas.', style: AppText.helper),
                        for (final question in quiz.questions) ...[
                          _QuestionCard(
                            lessonId: quiz.lessonId,
                            question: question,
                          ),
                          const SizedBox(height: AppSpace.md),
                        ],
                        const SizedBox(height: AppSpace.md),
                      ],
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({required this.lessonId, required this.question});

  final String lessonId;
  final AdminQuestion question;

  @override
  Widget build(BuildContext context) {
    return GdrCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(question.text, style: AppText.titleTile),
          const SizedBox(height: AppSpace.sm),
          for (final (index, option) in question.options.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.xxs),
              child: _Option(
                text: option,
                correct: index == question.correctIndex,
              ),
            ),
          const SizedBox(height: AppSpace.sm),
          GdrButton.secondary(
            label: 'Editar pregunta',
            arrow: true,
            onPressed: () =>
                context.go(AppRoutes.adminQuestion(lessonId, question.id)),
          ),
        ],
      ),
    );
  }
}

/// Una opción; la correcta lleva ícono y la palabra "Correcta" (§12).
class _Option extends StatelessWidget {
  const _Option({required this.text, required this.correct});

  final String text;
  final bool correct;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          correct ? AppIcons.checkCircle : AppIcons.chevronRight,
          size: 18,
          color: correct ? AppColors.teal : AppColors.textMuted,
        ),
        const SizedBox(width: AppSpace.xs),
        Expanded(
          child: Text(
            correct ? '$text (correcta)' : text,
            style: correct
                ? AppText.body.copyWith(color: AppColors.teal)
                : AppText.body,
          ),
        ),
      ],
    );
  }
}
