import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/core_providers.dart';
import '../../../../core/domain/events/progress_event.dart';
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
import '../trivia_origin.dart';
import '../viewmodels/trivia_viewmodel.dart';
import '../widgets/answer_options.dart';

/// Trivia en progreso (patrón Pregunta / Juego, estándar §9). Sin tiempo
/// límite ni vidas: equivocarse también enseña (plan §2.1, "sin presión").
class TriviaScreen extends ConsumerWidget {
  const TriviaScreen({
    super.key,
    required this.lessonId,
    this.origin = TriviaOrigin.play,
  });

  final String lessonId;

  /// Retos (una trivia suelta) o Lecciones (la de una lección).
  final TriviaOrigin origin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trivia = ref.watch(triviaViewModelProvider(lessonId));
    return GdrScreen(
      children: [
        ScreenHeader(
          backLabel: origin.backLabel,
          backLocation: origin.backLocation,
          overline: 'Trivia',
          title: trivia.value?.quiz.title ?? 'Trivia',
        ),
        AsyncValueView(
          value: trivia,
          onRetry: () => ref.invalidate(triviaViewModelProvider(lessonId)),
          exitLabel: 'Volver a ${origin.backLabel}',
          exitLocation: origin.backLocation,
          data: (state) =>
              _TriviaBody(lessonId: lessonId, origin: origin, state: state),
        ),
      ],
    );
  }
}

class _TriviaBody extends ConsumerStatefulWidget {
  const _TriviaBody({
    required this.lessonId,
    required this.origin,
    required this.state,
  });

  final String lessonId;
  final TriviaOrigin origin;
  final TriviaState state;

  @override
  ConsumerState<_TriviaBody> createState() => _TriviaBodyState();
}

class _TriviaBodyState extends ConsumerState<_TriviaBody> {
  final _questionKey = GlobalKey();

  TriviaViewModel get _viewModel =>
      ref.read(triviaViewModelProvider(widget.lessonId).notifier);

  void _next() {
    _viewModel.next();
    // La pregunta nueva queda arriba: nadie se queda mirando el botón.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _questionKey.currentContext;
      if (target == null || !mounted) return;
      Scrollable.ensureVisible(
        target,
        alignment: 0.1,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : AppMotion.standard,
        curve: AppMotion.easeOut,
      );
    });
  }

  Future<void> _finish() async {
    final sent = await _viewModel.finish();
    if (!mounted) return;
    if (sent) {
      context.go(widget.origin.result(widget.lessonId));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No pudimos guardar tu resultado. Inténtalo otra vez en un momento.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final question = state.current;
    final selected = state.selected;
    final reward = ref.watch(
      progressRulesProvider.select(
        (rules) =>
            rules.value?.pointsByEvent[ProgressEventType.quizCompleted] ?? 0,
      ),
    );
    final answered = state.answers.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpace.xs,
          runSpacing: AppSpace.xs,
          children: [
            GdrChip('Pregunta ${state.index + 1} de ${state.total}'),
            if (reward > 0)
              GdrChip(
                '${formatReward(reward)} al terminar',
                variant: GdrChipVariant.reward,
                icon: AppIcons.drop,
              ),
          ],
        ),
        const SizedBox(height: AppSpace.md),
        GdrSegmentedProgress(
          total: state.total,
          completed: answered,
          semanticLabel: '$answered de ${state.total} preguntas respondidas',
        ),
        const SizedBox(height: AppSpace.block),
        GdrCard.hero(
          key: _questionKey,
          child: Semantics(
            header: true,
            child: Text(
              question.text,
              style: AppText.titleFeature.copyWith(color: AppColors.onDark),
            ),
          ),
        ),
        const SizedBox(height: AppSpace.block),
        AnswerOptions(
          question: question,
          selected: selected,
          confirmed: state.confirmed,
          onSelect: _viewModel.select,
        ),
        const SizedBox(height: AppSpace.md),
        if (state.confirmed && selected != null)
          AnswerFeedback(question: question, selected: selected)
        else if (selected != null)
          SelectionStatus(selected)
        else
          Text('Toca la opción que creas correcta.', style: AppText.helper),
        const SizedBox(height: AppSpace.block),
        if (!state.confirmed)
          GdrButton(
            label: 'Confirmar respuesta',
            onPressed: selected == null ? null : _viewModel.confirm,
          )
        else if (!state.isLast)
          GdrButton(label: 'Siguiente pregunta', arrow: true, onPressed: _next)
        else
          GdrButton(
            label: state.finishing ? 'Guardando…' : 'Ver mi resultado',
            arrow: !state.finishing,
            onPressed: state.finishing ? null : _finish,
          ),
        const SizedBox(height: AppSpace.block),
        const InfoBox(
          title: 'Sin prisa',
          message:
              'No hay tiempo límite. Si te equivocas, igual aprendes algo '
              'nuevo del río.',
        ),
      ],
    );
  }
}
