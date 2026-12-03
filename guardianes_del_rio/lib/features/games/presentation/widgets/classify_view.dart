import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_card.dart';
import '../../domain/entities/classify_play.dart';
import '../../domain/entities/game.dart';
import '../viewmodels/game_play_viewmodels.dart';
import 'game_widgets.dart';

/// Reto de clasificar (ADR-0028), para "Mitos y datos" y "¿Esto se
/// reporta?". Se ve una tarjeta a la vez, con un botón por categoría. Al
/// responder, la app explica la respuesta y dice de dónde sale el dato. Con
/// dos categorías la tarjeta también se desliza: a la izquierda la primera y a
/// la derecha la segunda. Los botones siguen ahí para el lector de pantalla.
class ClassifyView extends ConsumerStatefulWidget {
  const ClassifyView({
    super.key,
    required this.config,
    required this.reward,
    required this.onSolved,
    required this.saving,
  });

  final ClassifyConfig config;
  final int? reward;
  final VoidCallback onSolved;
  final bool saving;

  @override
  ConsumerState<ClassifyView> createState() => _ClassifyViewState();
}

class _ClassifyViewState extends ConsumerState<ClassifyView> {
  /// Distancia que hay que deslizar para responder.
  static const _swipeDistance = 96.0;

  var _drag = 0.0;

  ClassifyViewModel get _viewModel =>
      ref.read(classifyViewModelProvider(widget.config).notifier);

  bool get _swipes => widget.config.categories.length == 2;

  void _choose(String categoryId) {
    _viewModel.choose(categoryId);
    setState(() => _drag = 0);
  }

  void _endDrag(DragEndDetails _) {
    if (_drag.abs() < _swipeDistance) {
      setState(() => _drag = 0);
      return;
    }
    final categories = widget.config.categories;
    _choose(_drag < 0 ? categories.first.id : categories.last.id);
  }

  @override
  Widget build(BuildContext context) {
    final play = ref.watch(classifyViewModelProvider(widget.config));
    final answered = play.answers.where((answer) => answer != null).length;
    final answer = play.answer;
    final still = MediaQuery.disableAnimationsOf(context);
    final canSwipe = _swipes && answer == null;
    final card = GamePromptCard(prompt: play.card.text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GameProgressHeader(
          progressLabel: 'Tarjeta ${play.index + 1} de ${play.total}',
          completed: answered,
          total: play.total,
          reward: widget.reward,
        ),
        const SizedBox(height: AppSpace.block),
        GestureDetector(
          key: const Key('classify-card'),
          onHorizontalDragUpdate: canSwipe
              ? (details) => setState(() => _drag += details.delta.dx)
              : null,
          onHorizontalDragEnd: canSwipe ? _endDrag : null,
          child: still || _drag == 0
              ? card
              : Transform.translate(
                  offset: Offset(_drag, 0),
                  child: Transform.rotate(angle: _drag / 1200, child: card),
                ),
        ),
        if (canSwipe) ...[
          const SizedBox(height: AppSpace.xs),
          ExcludeSemantics(
            child: Text(
              '← ${widget.config.categories.first.label}   ·   '
              '${widget.config.categories.last.label} →',
              textAlign: TextAlign.center,
              style: AppText.helper.copyWith(color: AppColors.textMuted),
            ),
          ),
        ],
        const SizedBox(height: AppSpace.block),
        if (answer == null)
          _CategoryButtons(
            categories: widget.config.categories,
            onChoose: _choose,
          )
        else ...[
          _AnswerPanel(config: widget.config, play: play),
          const SizedBox(height: AppSpace.block),
          if (play.isComplete)
            GameSolvedPanel(
              message:
                  'Acertaste ${play.rightCount} de ${play.total} tarjetas.',
              explanation: widget.config.explanation,
              saving: widget.saving,
              onFinish: widget.onSolved,
            )
          else
            GdrButton(
              label: 'Siguiente tarjeta',
              arrow: true,
              onPressed: _viewModel.next,
            ),
        ],
      ],
    );
  }
}

/// Un botón por categoría, uno debajo del otro: los textos largos ("Aléjate y
/// luego repórtalo") no se cortan con el texto al 130 %.
class _CategoryButtons extends StatelessWidget {
  const _CategoryButtons({required this.categories, required this.onChoose});

  final List<ClassifyCategory> categories;
  final ValueChanged<String> onChoose;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (index, category) in categories.indexed) ...[
        if (index > 0) const SizedBox(height: AppSpace.sm),
        GdrButton.secondary(
          label: category.label,
          icon: contentIcon(category.iconName),
          onPressed: () => onChoose(category.id),
        ),
      ],
    ],
  );
}

/// Lo que se respondió, cuál era la respuesta y por qué, con su fuente.
class _AnswerPanel extends StatelessWidget {
  const _AnswerPanel({required this.config, required this.play});

  final ClassifyConfig config;
  final ClassifyPlay play;

  @override
  Widget build(BuildContext context) {
    final card = play.card;
    final right = play.isRight(play.index);
    final correct = config.category(card.answer)!.label;
    final chosen = config.category(play.answer!)!.label;
    final sourceLabel = card.sourceLabel;
    return GdrCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GameFeedback(
            right
                ? '¡Correcto! Es «$correct».'
                : 'Elegiste «$chosen», pero es «$correct».',
            tone: right ? FeedbackTone.good : FeedbackTone.hint,
          ),
          const SizedBox(height: AppSpace.sm),
          Text(card.explanation, style: AppText.body),
          if (sourceLabel != null) ...[
            const SizedBox(height: AppSpace.sm),
            SourceNote(sourceLabel),
          ],
        ],
      ),
    );
  }
}
