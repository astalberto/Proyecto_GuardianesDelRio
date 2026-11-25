import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_card.dart';
import '../../../../core/widgets/gdr_pressable.dart';
import '../../domain/entities/estimate_play.dart';
import '../../domain/entities/game.dart';
import '../viewmodels/game_play_viewmodels.dart';
import 'game_widgets.dart';

/// ¿Cuánto crees? (ADR-0028): se estima un dato del periódico con un
/// deslizador y, al comprobar, la app muestra el dato real, qué tan cerca se
/// quedó y de dónde sale. Los botones − y + mueven un paso, para ajustar sin
/// arrastrar.
class EstimateView extends ConsumerStatefulWidget {
  const EstimateView({
    super.key,
    required this.config,
    required this.reward,
    required this.onSolved,
    required this.saving,
  });

  final EstimateConfig config;
  final int? reward;
  final VoidCallback onSolved;
  final bool saving;

  @override
  ConsumerState<EstimateView> createState() => _EstimateViewState();
}

class _EstimateViewState extends ConsumerState<EstimateView> {
  /// Lo que marca el deslizador en la pregunta de ahora; `null` al empezarla.
  double? _value;

  EstimateViewModel get _viewModel =>
      ref.read(estimateViewModelProvider(widget.config).notifier);

  void _next() {
    _viewModel.next();
    setState(() => _value = null);
  }

  @override
  Widget build(BuildContext context) {
    final play = ref.watch(estimateViewModelProvider(widget.config));
    final question = play.question;
    final value = play.guess ?? _value ?? EstimatePlay.startValue(question);
    final checked = play.checked;
    void move(double to) =>
        setState(() => _value = EstimatePlay.snap(question, to));
    final checkedCount = play.guesses.where((guess) => guess != null).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GameProgressHeader(
          progressLabel: 'Dato ${play.index + 1} de ${play.total}',
          completed: checkedCount,
          total: play.total,
          reward: widget.reward,
        ),
        const SizedBox(height: AppSpace.block),
        GamePromptCard(prompt: question.prompt, overline: 'Estima'),
        const SizedBox(height: AppSpace.block),
        Text(
          formatEstimate(value, question.unit),
          key: const Key('estimate-value'),
          textAlign: TextAlign.center,
          style: AppText.titleFeature.copyWith(color: AppColors.navy),
        ),
        Row(
          children: [
            _StepButton(
              icon: AppIcons.zoomOut,
              label: 'Bajar un paso',
              onTap: checked ? null : () => move(value - question.step),
            ),
            Expanded(
              child: Slider(
                key: const Key('estimate-slider'),
                value: value,
                min: question.min,
                max: question.max,
                divisions: ((question.max - question.min) / question.step)
                    .round(),
                label: formatEstimate(value, question.unit),
                semanticFormatterCallback: (value) =>
                    formatEstimate(value, question.unit),
                onChanged: checked ? null : move,
              ),
            ),
            _StepButton(
              icon: AppIcons.zoomIn,
              label: 'Subir un paso',
              onTap: checked ? null : () => move(value + question.step),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.block),
        if (!checked)
          GdrButton(
            label: 'Comprobar',
            onPressed: () => _viewModel.check(value),
          )
        else ...[
          _Reveal(question: question, guess: play.guess!),
          const SizedBox(height: AppSpace.block),
          if (play.isComplete)
            GameSolvedPanel(
              message:
                  'Quedaste justo o muy cerca en ${play.goodCount} de '
                  '${play.total} datos.',
              explanation: widget.config.explanation,
              saving: widget.saving,
              onFinish: widget.onSolved,
            )
          else
            GdrButton(label: 'Siguiente dato', arrow: true, onPressed: _next),
        ],
      ],
    );
  }
}

/// "76,6 l/m²", "56 %": con coma decimal y sin decimales si no hacen falta.
String formatEstimate(double value, String unit) {
  final number = value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toStringAsFixed(1).replaceAll('.', ',');
  return '$number $unit';
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => GdrPressable(
    onTap: onTap,
    semanticLabel: label,
    borderRadius: AppRadius.brPill,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: AppColors.border),
    ),
    child: SizedBox.square(
      dimension: 44,
      child: Icon(
        icon,
        size: 20,
        color: onTap == null ? AppColors.textMuted : AppColors.navy,
      ),
    ),
  );
}

/// El dato del periódico, lo que se estimó y qué tan cerca quedó.
class _Reveal extends StatelessWidget {
  const _Reveal({required this.question, required this.guess});

  final EstimateQuestion question;
  final double guess;

  @override
  Widget build(BuildContext context) {
    final closeness = Closeness.of(question, guess);
    final sourceLabel = question.sourceLabel;
    final said = formatEstimate(guess, question.unit);
    final real = formatEstimate(question.answer, question.unit);
    return GdrCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GameFeedback(
            closeness == Closeness.exact
                ? '¡Justo! Dijiste $said y el dato es $real.'
                : '${closeness.label}: dijiste $said y el dato es $real.',
            tone: closeness.isGood ? FeedbackTone.good : FeedbackTone.hint,
          ),
          const SizedBox(height: AppSpace.sm),
          Text(question.explanation, style: AppText.body),
          if (sourceLabel != null) ...[
            const SizedBox(height: AppSpace.sm),
            SourceNote(sourceLabel),
          ],
        ],
      ),
    );
  }
}
