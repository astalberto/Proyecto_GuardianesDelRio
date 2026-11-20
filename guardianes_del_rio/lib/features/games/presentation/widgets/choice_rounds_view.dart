import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/gdr_pressable.dart';
import '../../domain/entities/choice_rounds_play.dart';
import '../../domain/entities/game.dart';
import '../viewmodels/game_play_viewmodels.dart';
import 'game_widgets.dart';

/// Rondas de elegir: el detective del río, encuentra los errores y el reto
/// visual (ADR-0024). Cada ronda cierra con el dato del periódico.
class ChoiceRoundsView extends ConsumerStatefulWidget {
  const ChoiceRoundsView({
    super.key,
    required this.config,
    required this.reward,
    required this.onSolved,
    required this.saving,
  });

  final ChoiceRoundsConfig config;
  final int? reward;
  final VoidCallback onSolved;
  final bool saving;

  @override
  ConsumerState<ChoiceRoundsView> createState() => _ChoiceRoundsViewState();
}

class _ChoiceRoundsViewState extends ConsumerState<ChoiceRoundsView> {
  final _promptKey = GlobalKey();
  String? _feedback;
  var _tone = FeedbackTone.neutral;

  ChoiceRoundsViewModel get _viewModel =>
      ref.read(choiceRoundsViewModelProvider(widget.config).notifier);

  void _tap(ChoiceRound round, int index) {
    final option = round.options[index];
    final result = _viewModel.tap(index);
    setState(() {
      switch (result) {
        case ChoiceTapResult.found:
          _feedback = '¡Bien visto! ${option.text}.';
          _tone = FeedbackTone.good;
        case ChoiceTapResult.notThisOne:
          _feedback =
              '"${option.text}" no es una de las que buscamos. Mira otra.';
          _tone = FeedbackTone.hint;
        case ChoiceTapResult.colored:
          _feedback = '¡Le diste color a ${option.text.toLowerCase()}!';
          _tone = FeedbackTone.good;
        case ChoiceTapResult.chosen:
          _feedback = 'Elegiste: ${option.text}.';
          _tone = FeedbackTone.good;
        case ChoiceTapResult.ignored:
          break;
      }
    });
  }

  void _nextRound() {
    _viewModel.nextRound();
    setState(() => _feedback = null);
    // La consigna nueva queda arriba.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _promptKey.currentContext;
      if (target == null || !mounted) return;
      Scrollable.ensureVisible(target, alignment: 0.1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final play = ref.watch(choiceRoundsViewModelProvider(widget.config));
    final round = play.round;
    final done = play.selected.length;
    final noun = switch (round.mode) {
      ChoiceMode.find => 'encontradas',
      ChoiceMode.color => 'con color',
      ChoiceMode.choose => 'elegida',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GameProgressHeader(
          extraChip: play.roundCount > 1
              ? 'Parte ${play.roundIndex + 1} de ${play.roundCount}'
              : null,
          progressLabel: '$done de ${round.target} $noun',
          completed: done,
          total: round.target,
          reward: widget.reward,
        ),
        const SizedBox(height: AppSpace.block),
        GamePromptCard(
          key: _promptKey,
          overline: round.title,
          prompt: round.prompt,
        ),
        const SizedBox(height: AppSpace.block),
        for (var index = 0; index < round.options.length; index += 2) ...[
          if (index > 0) const SizedBox(height: AppSpace.sm),
          GdrRow(
            children: [
              _OptionTile(
                option: round.options[index],
                mode: round.mode,
                state: _stateOf(play, index),
                onTap: () => _tap(round, index),
              ),
              if (index + 1 < round.options.length)
                _OptionTile(
                  option: round.options[index + 1],
                  mode: round.mode,
                  state: _stateOf(play, index + 1),
                  onTap: () => _tap(round, index + 1),
                )
              else
                const SizedBox.shrink(),
            ],
          ),
        ],
        const SizedBox(height: AppSpace.md),
        if (_feedback case final feedback?) GameFeedback(feedback, tone: _tone),
        const SizedBox(height: AppSpace.block),
        if (play.isComplete)
          GameSolvedPanel(
            message: play.roundCount > 1
                ? 'Completaste las ${play.roundCount} partes.'
                : 'Completaste el reto.',
            explanation: round.explanation,
            saving: widget.saving,
            onFinish: widget.onSolved,
          )
        else if (play.roundComplete) ...[
          if (round.explanation case final explanation?)
            InfoBox(
              tone: InfoBoxTone.success,
              title: '¡Parte resuelta!',
              message: explanation,
            ),
          const SizedBox(height: AppSpace.block),
          GdrButton(
            label: 'Siguiente parte',
            arrow: true,
            onPressed: _nextRound,
          ),
        ] else
          const NoRushBox(),
      ],
    );
  }

  static _TileState _stateOf(ChoiceRoundsPlay play, int index) =>
      play.selected.contains(index)
      ? _TileState.selected
      : play.dismissed.contains(index)
      ? _TileState.dismissed
      : play.roundComplete
      ? _TileState.inactive
      : _TileState.idle;
}

enum _TileState { idle, selected, dismissed, inactive }

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.option,
    required this.mode,
    required this.state,
    required this.onTap,
  });

  final ChoiceOption option;
  final ChoiceMode mode;
  final _TileState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final selected = state == _TileState.selected;
    final dismissed = state == _TileState.dismissed;
    // En "colorea", lo que falta tocar va en gris: el color aparece al tocar.
    final grey = mode == ChoiceMode.color && !selected;
    final (background, border) = selected
        ? (AppColors.successBackground, AppColors.success)
        : dismissed
        ? (AppColors.warningBackground, AppColors.warning)
        : (AppColors.surface, AppColors.border);
    final tag = switch ((state, mode)) {
      (_TileState.selected, ChoiceMode.find) => 'Encontrada',
      (_TileState.selected, ChoiceMode.color) => 'Con color',
      (_TileState.selected, ChoiceMode.choose) => 'Tu respuesta',
      (_TileState.dismissed, _) => 'No era',
      _ => null,
    };
    return GdrPressable(
      onTap: state == _TileState.idle ? onTap : null,
      selected: selected,
      semanticLabel: tag == null ? option.text : '${option.text}, $tag',
      borderRadius: AppRadius.brLg,
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadius.brLg,
        border: Border.all(
          color: border,
          width: selected || dismissed ? 1.5 : 1,
        ),
      ),
      child: ExcludeSemantics(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 112),
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    GdrIconBadge(
                      icon: contentIcon(option.iconName),
                      size: 40,
                      background: grey
                          ? AppColors.lockedBackground
                          : AppColors.tint,
                      foreground: grey
                          ? AppColors.locked
                          : selected
                          ? AppColors.success
                          : AppColors.teal,
                    ),
                    const Spacer(),
                    if (selected)
                      const Icon(AppIcons.checkCircle, color: AppColors.success)
                    else if (dismissed)
                      const Icon(AppIcons.idea, color: AppColors.warning),
                  ],
                ),
                const SizedBox(height: AppSpace.xs),
                Text(
                  option.text,
                  style: AppText.label.copyWith(
                    color: dismissed ? AppColors.textMuted : AppColors.textBody,
                  ),
                ),
                if (tag != null)
                  Text(
                    tag,
                    style: AppText.helper.copyWith(
                      color: selected ? AppColors.success : AppColors.warning,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
