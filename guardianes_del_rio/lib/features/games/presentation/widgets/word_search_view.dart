import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_chip.dart';
import '../../domain/entities/game.dart';
import '../../domain/entities/grid_cell.dart';
import '../../domain/entities/word_search_play.dart';
import '../viewmodels/game_play_viewmodels.dart';
import 'game_widgets.dart';

/// Sopa de letras con la grilla del periódico. Se marca una palabra
/// arrastrando el dedo o, si arrastrar cuesta, tocando su primera y su última
/// letra.
class WordSearchView extends ConsumerStatefulWidget {
  const WordSearchView({
    super.key,
    required this.config,
    required this.reward,
    required this.onSolved,
    required this.saving,
  });

  final WordSearchConfig config;
  final int? reward;
  final VoidCallback onSolved;
  final bool saving;

  @override
  ConsumerState<WordSearchView> createState() => _WordSearchViewState();
}

class _WordSearchViewState extends ConsumerState<WordSearchView> {
  GridCell? _dragStart;
  List<GridCell> _preview = const [];

  /// Primera letra tocada, esperando la última.
  GridCell? _anchor;
  GridCell? _hint;
  String? _feedback;
  var _tone = FeedbackTone.neutral;

  WordSearchViewModel get _viewModel =>
      ref.read(wordSearchViewModelProvider(widget.config).notifier);

  void _say(String message, FeedbackTone tone) {
    _feedback = message;
    _tone = tone;
  }

  void _start(GridCell cell) => setState(() {
    _dragStart = cell;
    _preview = [cell];
  });

  void _update(WordSearchPlay play, GridCell cell) {
    final start = _dragStart;
    if (start == null) return;
    setState(() => _preview = play.snapLine(start, cell));
  }

  void _end() {
    final preview = _preview;
    final start = _dragStart;
    setState(() {
      _dragStart = null;
      _preview = const [];
      if (start == null) return;
      if (preview.length > 1) {
        _anchor = null;
        _commit(preview.first, preview.last);
        return;
      }
      // Un toque: primera letra y después la última.
      final anchor = _anchor;
      if (anchor == null) {
        _anchor = start;
        _say('Ahora toca la última letra de la palabra.', FeedbackTone.neutral);
      } else if (anchor == start) {
        _anchor = null;
        _say('Listo, empieza de nuevo.', FeedbackTone.neutral);
      } else {
        _anchor = null;
        _commit(anchor, start);
      }
    });
  }

  void _commit(GridCell start, GridCell end) {
    final move = _viewModel.select(start, end);
    switch (move.result) {
      case WordSearchResult.found:
        _hint = null;
        _say('¡Encontraste ${move.word}!', FeedbackTone.good);
      case WordSearchResult.alreadyFound:
        _say(
          '${move.word} ya la encontraste. ¡Busca otra!',
          FeedbackTone.neutral,
        );
      case WordSearchResult.notAWord:
        _say(
          'Ahí no hay una palabra de la lista. Prueba en otra dirección: '
          'también van en diagonal y al revés.',
          FeedbackTone.hint,
        );
    }
  }

  void _showHint(WordSearchPlay play) => setState(() {
    _hint = play.hint();
    _say(
      'La letra con borde lima es el comienzo de una palabra que falta.',
      FeedbackTone.neutral,
    );
  });

  @override
  Widget build(BuildContext context) {
    final play = ref.watch(wordSearchViewModelProvider(widget.config));
    final total = play.words.length;
    final found = play.found.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GameProgressHeader(
          progressLabel: '$found de $total palabras',
          completed: found,
          total: total,
          reward: widget.reward,
        ),
        const SizedBox(height: AppSpace.block),
        const GamePromptCard(
          prompt:
              'Arrastra el dedo sobre una palabra, o toca su primera y su '
              'última letra.',
        ),
        const SizedBox(height: AppSpace.block),
        _Board(
          play: play,
          preview: _preview,
          anchor: _anchor,
          hint: _hint,
          onStart: _start,
          onUpdate: (cell) => _update(play, cell),
          onEnd: _end,
        ),
        const SizedBox(height: AppSpace.md),
        if (_feedback case final feedback?) GameFeedback(feedback, tone: _tone),
        const SizedBox(height: AppSpace.md),
        Text('Palabras', style: AppText.titleTile),
        const SizedBox(height: AppSpace.xs),
        Wrap(
          spacing: AppSpace.xs,
          runSpacing: AppSpace.xs,
          children: [
            for (final word in play.words)
              play.found.containsKey(word)
                  ? GdrChip(
                      word,
                      variant: GdrChipVariant.success,
                      icon: AppIcons.check,
                      semanticLabel: '$word, encontrada',
                    )
                  : GdrChip(
                      word,
                      variant: GdrChipVariant.surface,
                      semanticLabel: '$word, por encontrar',
                    ),
          ],
        ),
        const SizedBox(height: AppSpace.block),
        if (play.isComplete)
          GameSolvedPanel(
            message: 'Encontraste las $total palabras.',
            saving: widget.saving,
            onFinish: widget.onSolved,
          )
        else ...[
          GdrButton.secondary(
            label: 'Dame una pista',
            icon: AppIcons.idea,
            onPressed: () => _showHint(play),
          ),
          const SizedBox(height: AppSpace.block),
          const NoRushBox(),
        ],
      ],
    );
  }
}

class _Board extends StatelessWidget {
  const _Board({
    required this.play,
    required this.preview,
    required this.anchor,
    required this.hint,
    required this.onStart,
    required this.onUpdate,
    required this.onEnd,
  });

  final WordSearchPlay play;
  final List<GridCell> preview;
  final GridCell? anchor;
  final GridCell? hint;
  final ValueChanged<GridCell> onStart;
  final ValueChanged<GridCell> onUpdate;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    final foundCells = play.foundCells;
    final marked = {...preview, ?anchor};
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.maxWidth / play.columns;
        GridCell cellAt(Offset position) => GridCell(
          (position.dy / size).floor().clamp(0, play.rows - 1),
          (position.dx / size).floor().clamp(0, play.columns - 1),
        );
        return Semantics(
          label:
              'Sopa de letras de ${play.rows} por ${play.columns}. '
              '${play.found.length} de ${play.words.length} palabras '
              'encontradas.',
          child: RawGestureDetector(
            key: const Key('word-search-board'),
            // El tablero se queda con el gesto desde que se toca: arrastrar
            // sobre las letras marca palabras en vez de desplazar la pantalla.
            gestures: {
              _ImmediatePanRecognizer:
                  GestureRecognizerFactoryWithHandlers<_ImmediatePanRecognizer>(
                    _ImmediatePanRecognizer.new,
                    (recognizer) => recognizer
                      ..onStart = ((details) =>
                          onStart(cellAt(details.localPosition)))
                      ..onUpdate = ((details) =>
                          onUpdate(cellAt(details.localPosition)))
                      ..onEnd = ((_) => onEnd())
                      ..onCancel = onEnd,
                  ),
            },
            child: ExcludeSemantics(
              child: MediaQuery.withNoTextScaling(
                // Las letras se ajustan al tamaño de la celda.
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    border: AppBorders.standard,
                    borderRadius: AppRadius.brMd,
                  ),
                  child: Column(
                    children: [
                      for (var row = 0; row < play.rows; row++)
                        Row(
                          children: [
                            for (
                              var column = 0;
                              column < play.columns;
                              column++
                            )
                              _LetterCell(
                                letter: play.letters[row][column],
                                size: size,
                                found: foundCells.contains(
                                  GridCell(row, column),
                                ),
                                marked: marked.contains(GridCell(row, column)),
                                hinted: hint == GridCell(row, column),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _LetterCell extends StatelessWidget {
  const _LetterCell({
    required this.letter,
    required this.size,
    required this.found,
    required this.marked,
    required this.hinted,
  });

  final String letter;
  final double size;
  final bool found;
  final bool marked;
  final bool hinted;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = marked
        ? (AppColors.lime, AppColors.navyDeep)
        : found
        ? (AppColors.teal, AppColors.onDark)
        : (Colors.transparent, AppColors.textBody);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(size / 2),
        border: hinted ? Border.all(color: AppColors.lime, width: 3) : null,
      ),
      child: Text(
        letter,
        style: AppText.label.copyWith(
          fontSize: size * 0.52,
          height: 1,
          fontWeight: FontWeight.w800,
          color: foreground,
        ),
      ),
    );
  }
}

/// Acepta el gesto en cuanto el dedo toca el tablero, antes que la lista que
/// lo contiene.
class _ImmediatePanRecognizer extends PanGestureRecognizer {
  _ImmediatePanRecognizer();

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}
