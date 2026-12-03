import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_card.dart';
import '../../../../core/widgets/gdr_form.dart';
import '../../../../core/widgets/gdr_pressable.dart';
import '../../domain/entities/crossword_play.dart';
import '../../domain/entities/game.dart';
import '../../domain/entities/grid_cell.dart';
import '../viewmodels/game_play_viewmodels.dart';
import 'game_widgets.dart';

/// Crucigrama: se elige una pista y se escribe la respuesta. Las letras de
/// las respuestas que la cruzan sirven de ayuda.
class CrosswordView extends ConsumerStatefulWidget {
  const CrosswordView({
    super.key,
    required this.config,
    required this.reward,
    required this.onSolved,
    required this.saving,
  });

  final CrosswordConfig config;
  final int? reward;
  final VoidCallback onSolved;
  final bool saving;

  @override
  ConsumerState<CrosswordView> createState() => _CrosswordViewState();
}

class _CrosswordViewState extends ConsumerState<CrosswordView> {
  final _answer = TextEditingController();
  int? _selected;
  String? _feedback;
  var _tone = FeedbackTone.neutral;

  CrosswordViewModel get _viewModel =>
      ref.read(crosswordViewModelProvider(widget.config).notifier);

  @override
  void dispose() {
    _answer.dispose();
    super.dispose();
  }

  int? _firstUnsolved(CrosswordPlay play) {
    final ordered = _ordered(play);
    for (final index in ordered) {
      if (!play.solved.contains(index)) return index;
    }
    return null;
  }

  /// Horizontales primero y, dentro de cada grupo, por número.
  static List<int> _ordered(CrosswordPlay play) {
    final entries = play.layout.entries;
    return List.generate(entries.length, (index) => index)..sort((a, b) {
      final byDirection =
          entries[a].direction.index - entries[b].direction.index;
      return byDirection != 0
          ? byDirection
          : entries[a].number - entries[b].number;
    });
  }

  void _select(int index) => setState(() {
    _selected = index;
    _answer.clear();
    _feedback = null;
  });

  void _check(CrosswordPlay play, int index) {
    final entry = play.layout.entries[index];
    final result = _viewModel.answer(index, _answer.text);
    setState(() {
      switch (result) {
        case CrosswordAnswerResult.correct:
          _feedback = '¡Correcto! ${entry.answer} va en el ${entry.number}.';
          _tone = FeedbackTone.good;
          _answer.clear();
          _selected = _firstUnsolved(
            ref.read(crosswordViewModelProvider(widget.config)),
          );
        case CrosswordAnswerResult.wrongLength:
          _feedback =
              'La respuesta tiene ${entry.answer.length} letras. Cuenta las '
              'casillas y prueba otra vez.';
          _tone = FeedbackTone.hint;
        case CrosswordAnswerResult.incorrect:
          _feedback =
              'Todavía no. Fíjate en las letras que ya tienes en la '
              'cuadrícula.';
          _tone = FeedbackTone.hint;
        case CrosswordAnswerResult.alreadySolved:
          _feedback = 'Esa pista ya está resuelta.';
          _tone = FeedbackTone.neutral;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final play = ref.watch(crosswordViewModelProvider(widget.config));
    final entries = play.layout.entries;
    final selected = play.isComplete ? null : _selected ?? _firstUnsolved(play);
    final solved = play.solved.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GameProgressHeader(
          progressLabel: '$solved de ${entries.length} pistas',
          completed: solved,
          total: entries.length,
          reward: widget.reward,
        ),
        const SizedBox(height: AppSpace.block),
        _Grid(
          play: play,
          highlighted: selected == null
              ? const {}
              : {...entries[selected].cells},
        ),
        const SizedBox(height: AppSpace.block),
        if (selected != null)
          _AnswerCard(
            play: play,
            index: selected,
            controller: _answer,
            onCheck: () => _check(play, selected),
          ),
        if (_feedback case final feedback?) ...[
          const SizedBox(height: AppSpace.md),
          GameFeedback(feedback, tone: _tone),
        ],
        const SizedBox(height: AppSpace.block),
        if (play.isComplete)
          GameSolvedPanel(
            message: 'Resolviste las ${entries.length} pistas del crucigrama.',
            saving: widget.saving,
            onFinish: widget.onSolved,
          )
        else
          for (final direction in CrosswordDirection.values) ...[
            Text(
              direction == CrosswordDirection.horizontal
                  ? 'Horizontales'
                  : 'Verticales',
              style: AppText.titleTile,
            ),
            const SizedBox(height: AppSpace.xs),
            for (final index in _ordered(play))
              if (entries[index].direction == direction)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpace.xs),
                  child: _ClueRow(
                    entry: entries[index],
                    solved: play.solved.contains(index),
                    selected: index == selected,
                    onTap: () => _select(index),
                  ),
                ),
            const SizedBox(height: AppSpace.md),
          ],
      ],
    );
  }
}

class _Grid extends StatelessWidget {
  const _Grid({required this.play, required this.highlighted});

  final CrosswordPlay play;
  final Set<GridCell> highlighted;

  @override
  Widget build(BuildContext context) {
    final layout = play.layout;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = math.min(constraints.maxWidth / layout.columns, 36.0);
        return Semantics(
          label:
              'Crucigrama de ${layout.rows} por ${layout.columns}. '
              '${play.solved.length} de ${layout.entries.length} respuestas '
              'escritas.',
          child: ExcludeSemantics(
            child: MediaQuery.withNoTextScaling(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var row = 0; row < layout.rows; row++)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (
                            var column = 0;
                            column < layout.columns;
                            column++
                          )
                            _GridCell(
                              size: size,
                              cell: GridCell(row, column),
                              play: play,
                              highlighted: highlighted.contains(
                                GridCell(row, column),
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _GridCell extends StatelessWidget {
  const _GridCell({
    required this.size,
    required this.cell,
    required this.play,
    required this.highlighted,
  });

  final double size;
  final GridCell cell;
  final CrosswordPlay play;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    if (play.layout.letterAt(cell) == null) {
      return SizedBox.square(dimension: size);
    }
    final number = play.layout.numberAt(cell);
    final letter = play.visibleLetter(cell);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: highlighted ? AppColors.tint : AppColors.surface,
        border: Border.all(
          color: highlighted ? AppColors.teal : AppColors.navy,
          width: highlighted ? 2 : 1,
        ),
      ),
      child: Stack(
        children: [
          if (number != null)
            Positioned(
              left: 2,
              top: 1,
              child: Text(
                '$number',
                style: AppText.footnote.copyWith(
                  fontSize: size * 0.28,
                  height: 1,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          if (letter != null)
            Center(
              child: Text(
                letter,
                style: AppText.label.copyWith(
                  fontSize: size * 0.5,
                  height: 1,
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _AnswerCard extends StatelessWidget {
  const _AnswerCard({
    required this.play,
    required this.index,
    required this.controller,
    required this.onCheck,
  });

  final CrosswordPlay play;
  final int index;
  final TextEditingController controller;
  final VoidCallback onCheck;

  @override
  Widget build(BuildContext context) {
    final entry = play.layout.entries[index];
    final known = play.knownLetters(index);
    final direction = entry.direction == CrosswordDirection.horizontal
        ? 'horizontal'
        : 'vertical';
    final knownCount = known.whereType<String>().length;
    return GdrCard.hero(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${entry.number} $direction · ${entry.answer.length} letras'
                .toUpperCase(),
            style: AppText.overline.copyWith(color: AppColors.lime),
          ),
          const SizedBox(height: AppSpace.xs),
          Semantics(
            header: true,
            child: Text(
              entry.clue.clue,
              style: AppText.titleCard.copyWith(color: AppColors.onDark),
            ),
          ),
          if (knownCount > 0) ...[
            const SizedBox(height: AppSpace.xs),
            Text(
              known.map((letter) => letter ?? '_').join(' '),
              semanticsLabel:
                  'Ya tienes $knownCount ${knownCount == 1 ? 'letra' : 'letras'} '
                  'de la cuadrícula',
              style: AppText.label.copyWith(
                color: AppColors.onDarkMuted,
                letterSpacing: 2,
              ),
            ),
          ],
          const SizedBox(height: AppSpace.md),
          TextField(
            key: const Key('crossword-answer'),
            controller: controller,
            textCapitalization: TextCapitalization.characters,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => onCheck(),
            style: AppText.bodyLead.copyWith(color: AppColors.textBody),
            decoration: gdrInputDecoration(hint: 'Escribe la respuesta'),
          ),
          const SizedBox(height: AppSpace.md),
          GdrButton(label: 'Comprobar', onPressed: onCheck),
        ],
      ),
    );
  }
}

class _ClueRow extends StatelessWidget {
  const _ClueRow({
    required this.entry,
    required this.solved,
    required this.selected,
    required this.onTap,
  });

  final CrosswordEntry entry;
  final bool solved;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = solved ? 'resuelta' : '${entry.answer.length} letras';
    return GdrPressable(
      onTap: solved ? null : onTap,
      selected: selected,
      semanticLabel: '${entry.number}. ${entry.clue.clue}, $status',
      borderRadius: AppRadius.brMd,
      decoration: BoxDecoration(
        color: solved ? AppColors.successBackground : AppColors.surface,
        borderRadius: AppRadius.brMd,
        border: selected ? AppBorders.selected : AppBorders.standard,
      ),
      child: ExcludeSemantics(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.md,
              vertical: AppSpace.sm,
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 28,
                  child: Text('${entry.number}', style: AppText.titleTile),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(entry.clue.clue, style: AppText.body),
                      Text(
                        solved ? entry.answer : status,
                        style: AppText.helper.copyWith(
                          color: solved
                              ? AppColors.success
                              : AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (solved)
                  const Icon(AppIcons.checkCircle, color: AppColors.success),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
