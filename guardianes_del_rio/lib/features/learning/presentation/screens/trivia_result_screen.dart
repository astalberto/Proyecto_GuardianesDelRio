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
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/quiz.dart';
import '../trivia_origin.dart';
import '../viewmodels/trivia_viewmodel.dart';
import '../widgets/answer_options.dart';
import '../../../../core/widgets/reward_widgets.dart';

/// Resultado de trivia (patrón Resultado / Confirmación, estándar §9).
class TriviaResultScreen extends ConsumerWidget {
  const TriviaResultScreen({
    super.key,
    required this.lessonId,
    this.origin = TriviaOrigin.play,
  });

  final String lessonId;

  /// La de una lección vuelve a Lecciones; la suelta, a Retos.
  final TriviaOrigin origin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final outcome = ref.watch(lastQuizOutcomeProvider);
    if (outcome == null || outcome.quiz.lessonId != lessonId) {
      return GdrScreen(
        children: [
          ScreenHeader(
            backLabel: origin.backLabel,
            backLocation: origin.backLocation,
            overline: 'Resultado',
            title: 'Resultado de trivia',
          ),
          EmptyView(
            title: 'Todavía no hay resultado',
            message: 'Juega esta trivia para ver cuánto sabes del río.',
            actionLabel: 'Ir a la trivia',
            actionLocation: origin.trivia(lessonId),
          ),
        ],
      );
    }
    final rewards = outcome.rewards;
    final pending = outcome.status == QuizSubmissionStatus.pending;
    final rejected = outcome.status == QuizSubmissionStatus.rejected;
    return GdrScreen(
      children: [
        ScreenHeader(
          backLabel: origin.backLabel,
          backLocation: origin.backLocation,
          overline: 'Resultado de trivia',
          title: outcome.quiz.title,
        ),
        RewardHeroCard(
          rewards: rewards,
          headline: '¡Tu conocimiento suma!',
          detail: 'Acertaste ${outcome.correct} de ${outcome.total} preguntas.',
          noPointsMessage: pending
              ? 'Tus Gotas XP se suman cuando vuelva el internet.'
              : rejected
              ? 'No pudimos registrar esta trivia, así que no sumó Gotas XP.'
              : 'Hoy esta trivia ya no suma: ya la hiciste hoy o llegaste al '
                    'tope de lo que repites. Mañana vuelve a sumar, y lo nuevo '
                    'suma siempre.',
        ),
        if (pending)
          const InfoBox(
            title: 'Sin internet',
            message:
                'Tu trivia quedó guardada en este teléfono. Se envía sola '
                'cuando vuelva la conexión.',
          ),
        if (rejected)
          const InfoBox(
            title: 'No se pudo registrar',
            message:
                'Tus respuestas están abajo, pero terminar esta trivia no sumó '
                'Gotas XP. No es tu culpa, y repetirla no cambiaría nada.',
          ),
        _AnswersReview(outcome),
        PointsComparison(rewards),
        AchievementsCard(rewards),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GdrButton(
              label: origin == TriviaOrigin.lesson
                  ? 'Seguir con las lecciones'
                  : 'Jugar otra trivia',
              arrow: true,
              onPressed: () => context.go(origin.backLocation),
            ),
            const SizedBox(height: AppSpace.md),
            GdrButton.secondary(
              label: 'Ver mi perfil',
              onPressed: () => context.go(AppRoutes.profile),
            ),
          ],
        ),
      ],
    );
  }
}

/// Repaso: qué acertó y, en lo que no, cuál era la respuesta. Así la trivia
/// también enseña.
class _AnswersReview extends StatelessWidget {
  const _AnswersReview(this.outcome);

  final QuizOutcome outcome;

  @override
  Widget build(BuildContext context) {
    return GdrCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text('Tus respuestas', style: AppText.titleTile),
          ),
          for (final question in outcome.quiz.questions)
            Builder(
              builder: (context) {
                final selected = outcome.answers[question.id];
                final right = selected != null && question.isCorrect(selected);
                final answer = question.options[question.correctIndex];
                return Padding(
                  padding: const EdgeInsets.only(top: AppSpace.md),
                  child: MergeSemantics(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          right ? AppIcons.checkCircle : AppIcons.idea,
                          size: 20,
                          color: right ? AppColors.success : AppColors.warning,
                        ),
                        const SizedBox(width: AppSpace.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                question.text,
                                style: AppText.body.copyWith(
                                  color: AppColors.textBody,
                                ),
                              ),
                              Text(
                                right
                                    ? 'Acertaste'
                                    : 'Era la '
                                          '${optionLetter(question.correctIndex)}: '
                                          '$answer',
                                style: AppText.label.copyWith(
                                  color: right
                                      ? AppColors.success
                                      : AppColors.warning,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
