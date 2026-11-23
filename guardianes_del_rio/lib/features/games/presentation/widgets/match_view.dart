import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/gdr_pressable.dart';
import '../../domain/entities/game.dart';
import '../../domain/entities/match_play.dart';
import '../viewmodels/game_play_viewmodels.dart';
import 'game_widgets.dart';

/// Une con líneas: se toca un concepto y su descripción (en cualquier
/// orden). Cada pareja acertada queda unida con una línea y un número.
class MatchView extends ConsumerStatefulWidget {
  const MatchView({
    super.key,
    required this.config,
    required this.reward,
    required this.onSolved,
    required this.saving,
  });

  final MatchConfig config;
  final int? reward;
  final VoidCallback onSolved;
  final bool saving;

  @override
  ConsumerState<MatchView> createState() => _MatchViewState();
}

class _MatchViewState extends ConsumerState<MatchView> {
  // Columnas anchas: a 360 y con el texto al 130 % las palabras largas
  // ("Contaminación") no se parten.
  static const _gap = 24.0;

  final _stackKey = GlobalKey();
  late final _rowKeys = [for (final _ in widget.config.pairs) GlobalKey()];
  List<double> _rowCenters = const [];
  String? _feedback;
  var _tone = FeedbackTone.neutral;

  MatchViewModel get _viewModel =>
      ref.read(matchViewModelProvider(widget.config).notifier);

  void _report(MatchResult result) => setState(() {
    switch (result) {
      case MatchResult.waiting:
        _feedback = 'Ahora toca su pareja en la otra columna.';
        _tone = FeedbackTone.neutral;
      case MatchResult.matched:
        _feedback = '¡Pareja correcta!';
        _tone = FeedbackTone.good;
      case MatchResult.notAPair:
        _feedback = 'Esas dos no van juntas. Prueba otra combinación.';
        _tone = FeedbackTone.hint;
      case MatchResult.ignored:
        break;
    }
  });

  /// Mide el centro de cada fila para dibujar las líneas.
  void _measure() {
    final stack = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    if (stack == null || !mounted) return;
    final centers = <double>[];
    for (final key in _rowKeys) {
      final row = key.currentContext?.findRenderObject() as RenderBox?;
      if (row == null) return;
      centers.add(
        row.localToGlobal(Offset(0, row.size.height / 2), ancestor: stack).dy,
      );
    }
    if (!_sameCenters(centers)) setState(() => _rowCenters = centers);
  }

  bool _sameCenters(List<double> centers) =>
      centers.length == _rowCenters.length &&
      Iterable.generate(centers.length)
          .every((index) => (centers[index] - _rowCenters[index]).abs() < 0.5);

  @override
  Widget build(BuildContext context) {
    final play = ref.watch(matchViewModelProvider(widget.config));
    final pairs = play.pairs;
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    final lines = [
      for (final MapEntry(key: left) in play.matched.entries)
        (left, play.rightOrder.indexOf(left)),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GameProgressHeader(
          progressLabel: '${play.matched.length} de ${pairs.length} parejas',
          completed: play.matched.length,
          total: pairs.length,
          reward: widget.reward,
        ),
        const SizedBox(height: AppSpace.block),
        const GamePromptCard(
          prompt: 'Toca un concepto y después la frase que lo explica.',
        ),
        const SizedBox(height: AppSpace.block),
        Stack(
          key: _stackKey,
          children: [
            Column(
              children: [
                for (var row = 0; row < pairs.length; row++) ...[
                  if (row > 0) const SizedBox(height: AppSpace.sm),
                  IntrinsicHeight(
                    key: _rowKeys[row],
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _MatchCard(
                            text: pairs[row].left,
                            icon: contentIcon(pairs[row].iconName),
                            number: play.isMatched(row) ? row + 1 : null,
                            selected: play.selectedLeft == row,
                            onTap: () => _report(_viewModel.tapLeft(row)),
                          ),
                        ),
                        const SizedBox(width: _gap),
                        Expanded(
                          child: _MatchCard(
                            text: pairs[play.rightOrder[row]].right,
                            number: play.isMatched(play.rightOrder[row])
                                ? play.rightOrder[row] + 1
                                : null,
                            selected:
                                play.selectedRight == play.rightOrder[row],
                            onTap: () => _report(
                              _viewModel.tapRight(play.rightOrder[row]),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
            if (_rowCenters.length == pairs.length)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _LinesPainter(
                      lines: [
                        for (final (left, right) in lines)
                          (_rowCenters[left], _rowCenters[right]),
                      ],
                      gap: _gap,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpace.md),
        if (_feedback case final feedback?) GameFeedback(feedback, tone: _tone),
        const SizedBox(height: AppSpace.block),
        if (play.isComplete)
          GameSolvedPanel(
            message: 'Uniste las ${pairs.length} parejas.',
            explanation: widget.config.explanation,
            saving: widget.saving,
            onFinish: widget.onSolved,
          )
        else
          const NoRushBox(),
      ],
    );
  }
}

class _MatchCard extends StatelessWidget {
  const _MatchCard({
    required this.text,
    required this.number,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String text;
  final IconData? icon;

  /// Número de la pareja cuando ya está unida.
  final int? number;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final number = this.number;
    final icon = this.icon;
    final matched = number != null;
    return GdrPressable(
      onTap: matched ? null : onTap,
      selected: selected || matched,
      semanticLabel: matched
          ? '$text, unida en la pareja $number'
          : selected
          ? '$text, elegida'
          : text,
      borderRadius: AppRadius.brLg,
      decoration: BoxDecoration(
        color: matched
            ? AppColors.successBackground
            : selected
            ? AppColors.tint
            : AppColors.surface,
        borderRadius: AppRadius.brLg,
        border: matched
            ? Border.all(color: AppColors.success, width: 1.5)
            : selected
            ? AppBorders.selected
            : AppBorders.standard,
      ),
      child: ExcludeSemantics(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 88),
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null || matched)
                  Row(
                    children: [
                      if (icon != null) GdrIconBadge(icon: icon, size: 32),
                      const Spacer(),
                      if (matched)
                        GdrIconBadge(
                          icon: AppIcons.check,
                          size: 28,
                          background: AppColors.success,
                          foreground: AppColors.onDark,
                        ),
                    ],
                  ),
                if (icon != null || matched)
                  const SizedBox(height: AppSpace.xs),
                Text(
                  text,
                  style: icon != null
                      ? AppText.label.copyWith(color: AppColors.navy)
                      : AppText.body,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Líneas teal entre las parejas unidas, en el espacio entre las columnas.
class _LinesPainter extends CustomPainter {
  _LinesPainter({required this.lines, required this.gap});

  /// (centro de la fila izquierda, centro de la fila derecha).
  final List<(double, double)> lines;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.teal
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final left = (size.width - gap) / 2;
    for (final (from, to) in lines) {
      canvas.drawLine(Offset(left, from), Offset(left + gap, to), paint);
    }
  }

  @override
  bool shouldRepaint(_LinesPainter oldDelegate) =>
      oldDelegate.lines.length != lines.length ||
      Iterable.generate(lines.length)
          .any((index) => oldDelegate.lines[index] != lines[index]);
}
