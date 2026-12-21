import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/core_providers.dart';
import '../../../../core/domain/events/progress_event.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_card.dart';
import '../../../../core/widgets/gdr_chip.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/gdr_progress_bar.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/lesson.dart';
import '../../domain/entities/question.dart';
import '../viewmodels/lesson_viewmodel.dart';
import '../widgets/answer_options.dart';
import '../widgets/lesson_table.dart';
import '../../../../core/widgets/reward_widgets.dart';

/// Lección paso a paso (F1.4): texto en dos niveles de lectura ("Saber más",
/// plan §2.2), imágenes con su descripción y bloques de preguntas con
/// retroalimentación inmediata.
class LessonScreen extends ConsumerWidget {
  const LessonScreen({super.key, required this.lessonId});

  final String lessonId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lesson = ref.watch(lessonViewModelProvider(lessonId));
    return GdrScreen(
      children: [
        ScreenHeader(
          backLabel: 'Lecciones',
          backLocation: AppRoutes.explore,
          overline: 'Lección',
          title: lesson.value?.lesson.title ?? 'Lección',
        ),
        AsyncValueView(
          value: lesson,
          onRetry: () => ref.invalidate(lessonViewModelProvider(lessonId)),
          exitLabel: 'Volver a las lecciones',
          exitLocation: AppRoutes.explore,
          data: (state) => state.completed
              ? _LessonCompleted(state)
              : _LessonStepView(lessonId: lessonId, state: state),
        ),
      ],
    );
  }
}

class _LessonStepView extends ConsumerWidget {
  const _LessonStepView({required this.lessonId, required this.state});

  final String lessonId;
  final LessonState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewModel = ref.read(lessonViewModelProvider(lessonId).notifier);
    final reward = ref.watch(
      progressRulesProvider.select(
        (rules) =>
            rules.value?.pointsByEvent[ProgressEventType.lessonCompleted] ?? 0,
      ),
    );
    final stepLabel = 'Paso ${state.step + 1} de ${state.stepCount}';
    final difficulty = state.lesson.difficulty;

    Future<void> complete() async {
      final saved = await viewModel.complete();
      if (!saved && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'No pudimos guardar tu avance. Inténtalo otra vez en un momento.',
            ),
          ),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpace.xs,
          runSpacing: AppSpace.xs,
          children: [
            GdrChip(
              difficultyLabel(difficulty),
              variant: difficulty == Difficulty.easy
                  ? GdrChipVariant.success
                  : GdrChipVariant.warning,
            ),
            if (reward > 0)
              GdrChip(
                '${formatReward(reward)} al terminar',
                variant: GdrChipVariant.reward,
                icon: AppIcons.drop,
              ),
          ],
        ),
        const SizedBox(height: AppSpace.md),
        Text(stepLabel, style: AppText.label.copyWith(color: AppColors.teal)),
        const SizedBox(height: 6),
        GdrProgressBar(
          value: (state.step + 1) / state.stepCount,
          semanticLabel: stepLabel,
        ),
        const SizedBox(height: AppSpace.block),
        switch (state.current) {
          TextStep(:final text, :final moreInfo) => _TextStepCard(
            text: text,
            moreInfo: moreInfo,
          ),
          ImageStep(:final imageUrl, :final altText) => _ImageStepCard(
            imageUrl: imageUrl,
            altText: altText,
          ),
          QuestionBlockStep(:final questionIds) => Column(
            children: [
              for (final (index, id) in questionIds.indexed) ...[
                if (index > 0) const SizedBox(height: AppSpace.md),
                if (state.question(id) case final question?)
                  _LessonQuestionCard(
                    question: question,
                    selected: state.selections[id],
                    confirmed: state.confirmed.contains(id),
                    onSelect: (option) => viewModel.select(id, option),
                    onConfirm: () => viewModel.confirm(id),
                  ),
              ],
            ],
          ),
        },
        const SizedBox(height: AppSpace.block),
        if (!state.canAdvance)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.md),
            child: Text(
              'Comprueba tus respuestas para seguir.',
              textAlign: TextAlign.center,
              style: AppText.helper,
            ),
          ),
        if (state.isLast)
          GdrButton(
            label: state.completing ? 'Guardando…' : 'Terminar lección',
            icon: AppIcons.checkCircle,
            onPressed: state.canAdvance && !state.completing ? complete : null,
          )
        else
          GdrButton(
            label: 'Siguiente',
            arrow: true,
            onPressed: state.canAdvance ? viewModel.next : null,
          ),
        if (state.step > 0) ...[
          const SizedBox(height: AppSpace.xs),
          GdrTextLink(
            label: '← Paso anterior',
            alignment: MainAxisAlignment.center,
            onPressed: viewModel.previous,
          ),
        ],
      ],
    );
  }
}

class _TextStepCard extends StatelessWidget {
  const _TextStepCard({required this.text, this.moreInfo});

  final String text;
  final String? moreInfo;

  @override
  Widget build(BuildContext context) {
    final moreInfo = this.moreInfo;
    return GdrCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text, style: AppText.reading),
          if (moreInfo != null) ...[
            const SizedBox(height: AppSpace.md),
            MoreInfo(
              child: Text(
                moreInfo,
                style: AppText.body.copyWith(color: AppColors.textBody),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ImageStepCard extends StatelessWidget {
  const _ImageStepCard({required this.imageUrl, required this.altText});

  final String imageUrl;
  final String altText;

  @override
  Widget build(BuildContext context) {
    return GdrCard(
      padding: const EdgeInsets.all(AppSpace.lg),
      child: Semantics(
        image: true,
        label: altText,
        child: ExcludeSemantics(
          child: ClipRRect(
            borderRadius: AppRadius.brLg,
            child: Image.network(
              imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) =>
                  Text(altText, style: AppText.body),
            ),
          ),
        ),
      ),
    );
  }
}

class _LessonQuestionCard extends StatelessWidget {
  const _LessonQuestionCard({
    required this.question,
    required this.selected,
    required this.confirmed,
    required this.onSelect,
    required this.onConfirm,
  });

  final Question question;
  final int? selected;
  final bool confirmed;
  final ValueChanged<int> onSelect;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final selected = this.selected;
    return GdrCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Align(
            alignment: Alignment.centerLeft,
            child: GdrChip('Pregunta', icon: AppIcons.help),
          ),
          const SizedBox(height: AppSpace.sm),
          Semantics(
            header: true,
            child: Text(question.text, style: AppText.titleTile),
          ),
          const SizedBox(height: AppSpace.md),
          AnswerOptions(
            question: question,
            selected: selected,
            confirmed: confirmed,
            onSelect: onSelect,
          ),
          const SizedBox(height: AppSpace.md),
          if (confirmed && selected != null)
            AnswerFeedback(question: question, selected: selected)
          else
            GdrButton.secondary(
              label: 'Comprobar',
              onPressed: selected == null ? null : onConfirm,
            ),
        ],
      ),
    );
  }
}

class _LessonCompleted extends StatelessWidget {
  const _LessonCompleted(this.state);

  final LessonState state;

  @override
  Widget build(BuildContext context) {
    final lessonId = state.lesson.id;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RewardHeroCard(
          rewards: state.rewards,
          headline: '¡Lección completada!',
          detail: 'Ahora sabes más sobre los ríos de Loja.',
          noPointsMessage: switch (state.save) {
            LessonSave.pending =>
              'Tus Gotas XP se suman cuando vuelva el internet.',
            LessonSave.notCounted =>
              'Sin cuenta, las lecciones no suman Gotas XP. Con una, tu '
                  'avance queda guardado.',
            LessonSave.rejected =>
              'No pudimos registrar esta lección, así que no sumó Gotas XP.',
            LessonSave.recorded || null =>
              'Ya habías terminado esta lección: tus Gotas XP siguen '
                  'guardadas.',
          },
        ),
        if (state.save == LessonSave.pending) ...[
          const SizedBox(height: AppSpace.block),
          const InfoBox(
            title: 'Sin internet',
            message:
                'Tu lección quedó guardada en este teléfono. Se envía sola '
                'cuando vuelva la conexión.',
          ),
        ],
        if (state.save == LessonSave.rejected) ...[
          const SizedBox(height: AppSpace.block),
          const InfoBox(
            title: 'No se pudo registrar',
            message:
                'No es tu culpa y no hace falta repetirla: lo que aprendiste '
                'sigue siendo tuyo.',
          ),
        ],
        const SizedBox(height: AppSpace.block),
        PointsComparison(state.rewards),
        const SizedBox(height: AppSpace.block),
        AchievementsCard(state.rewards),
        const SizedBox(height: AppSpace.block),
        if (state.content.hasQuestions) ...[
          GdrButton(
            label: 'Hacer la trivia',
            arrow: true,
            onPressed: () => context.go(AppRoutes.lessonTrivia(lessonId)),
          ),
          const SizedBox(height: AppSpace.md),
          GdrButton.secondary(
            label: 'Volver a las lecciones',
            onPressed: () => context.go(AppRoutes.explore),
          ),
        ] else
          GdrButton(
            label: 'Volver a las lecciones',
            onPressed: () => context.go(AppRoutes.explore),
          ),
      ],
    );
  }
}
