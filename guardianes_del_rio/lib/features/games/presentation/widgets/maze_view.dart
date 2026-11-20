import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/gdr_pressable.dart';
import '../../domain/entities/game.dart';
import '../../domain/entities/grid_cell.dart';
import '../../domain/entities/maze_play.dart';
import '../viewmodels/game_play_viewmodels.dart';
import 'game_widgets.dart';

/// Laberinto del agua: la gota baja desde la lluvia hasta el río. Se mueve
/// con las flechas o tocando una casilla vecina; las alcantarillas tapadas se
/// limpian al tocarlas.
class MazeView extends ConsumerStatefulWidget {
  const MazeView({
    super.key,
    required this.config,
    required this.reward,
    required this.onSolved,
    required this.saving,
  });

  final MazeConfig config;
  final int? reward;
  final VoidCallback onSolved;
  final bool saving;

  @override
  ConsumerState<MazeView> createState() => _MazeViewState();
}

class _MazeViewState extends ConsumerState<MazeView> {
  String? _feedback;
  var _tone = FeedbackTone.neutral;

  MazeViewModel get _viewModel =>
      ref.read(mazeViewModelProvider(widget.config).notifier);

  void _report(MazeMoveResult result, {MazeDirection? direction}) =>
      setState(() {
        switch (result) {
          case MazeMoveResult.moved:
            final play = ref.read(mazeViewModelProvider(widget.config));
            _feedback = direction == null
                ? 'El agua avanzó.'
                : 'El agua bajó ${direction.label}. '
                      'Fila ${play.position.row + 1}, columna '
                      '${play.position.column + 1}.';
            _tone = FeedbackTone.neutral;
          case MazeMoveResult.cleared:
            _feedback =
                '¡Destapaste la alcantarilla! Ahora el agua puede pasar por '
                'ahí.';
            _tone = FeedbackTone.good;
          case MazeMoveResult.blocked:
            _feedback = 'Por ahí no pasa el agua. Busca otro camino.';
            _tone = FeedbackTone.hint;
          case MazeMoveResult.reachedGoal:
            _feedback = '¡El agua llegó al ${widget.config.goalLabel}!';
            _tone = FeedbackTone.good;
        }
      });

  @override
  Widget build(BuildContext context) {
    final play = ref.watch(mazeViewModelProvider(widget.config));
    final config = widget.config;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GameProgressHeader(
          progressLabel: '${play.moves} movimientos',
          completed: play.isComplete ? 1 : 0,
          total: 1,
          reward: widget.reward,
        ),
        const SizedBox(height: AppSpace.block),
        GamePromptCard(
          prompt:
              'Lleva el agua de la ${config.startLabel.toLowerCase()} al '
              '${config.goalLabel}. Si una alcantarilla está tapada, tócala '
              'para limpiarla.',
        ),
        const SizedBox(height: AppSpace.md),
        _Legend(config: config),
        const SizedBox(height: AppSpace.md),
        _Board(
          play: play,
          onTap: play.isComplete
              ? null
              : (cell) => _report(_viewModel.moveTo(cell)),
        ),
        const SizedBox(height: AppSpace.md),
        if (_feedback case final feedback?) GameFeedback(feedback, tone: _tone),
        const SizedBox(height: AppSpace.block),
        if (play.isComplete)
          GameSolvedPanel(
            message: 'Llevaste el agua al río en ${play.moves} movimientos.',
            explanation: config.explanation,
            saving: widget.saving,
            onFinish: widget.onSolved,
          )
        else ...[
          _ArrowPad(
            onMove: (direction) =>
                _report(_viewModel.move(direction), direction: direction),
          ),
          const SizedBox(height: AppSpace.block),
          const NoRushBox(),
        ],
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.config});

  final MazeConfig config;

  @override
  Widget build(BuildContext context) {
    Widget item(
      IconData icon,
      Color background,
      Color foreground,
      String text,
    ) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        GdrIconBadge(
          icon: icon,
          size: 28,
          background: background,
          foreground: foreground,
        ),
        const SizedBox(width: AppSpace.xxs),
        Flexible(child: Text(text, style: AppText.helper)),
      ],
    );
    return Wrap(
      spacing: AppSpace.md,
      runSpacing: AppSpace.xs,
      children: [
        item(AppIcons.flood, AppColors.tint, AppColors.navy, config.startLabel),
        item(
          AppIcons.waves,
          AppColors.riverMalacatos,
          AppColors.navyDeep,
          config.goalLabel,
        ),
        item(
          AppIcons.pollution,
          AppColors.warningBackground,
          AppColors.warning,
          config.blockLabel,
        ),
        item(AppIcons.wall, AppColors.navy, AppColors.onDark, 'Casas y muros'),
      ],
    );
  }
}

class _Board extends StatelessWidget {
  const _Board({required this.play, required this.onTap});

  final MazePlay play;
  final ValueChanged<GridCell>? onTap;

  @override
  Widget build(BuildContext context) {
    final trail = play.trail.toSet();
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.maxWidth / play.columns;
        return Semantics(
          label:
              'Laberinto. El agua está en la fila ${play.position.row + 1}, '
              'columna ${play.position.column + 1}.',
          child: ClipRRect(
            borderRadius: AppRadius.brMd,
            child: Column(
              children: [
                for (var row = 0; row < play.rows; row++)
                  Row(
                    children: [
                      for (var column = 0; column < play.columns; column++)
                        _MazeCell(
                          key: Key('maze-$row-$column'),
                          size: size,
                          tile: play.tileAt(GridCell(row, column)),
                          wasBlock: play.cleared.contains(
                            GridCell(row, column),
                          ),
                          wet: trail.contains(GridCell(row, column)),
                          here: play.position == GridCell(row, column),
                          onTap:
                              onTap == null ||
                                  !play.position.isAdjacentTo(
                                    GridCell(row, column),
                                  )
                              ? null
                              : () => onTap!(GridCell(row, column)),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MazeCell extends StatelessWidget {
  const _MazeCell({
    super.key,
    required this.size,
    required this.tile,
    required this.wasBlock,
    required this.wet,
    required this.here,
    required this.onTap,
  });

  final double size;
  final MazeTile tile;
  final bool wasBlock;
  final bool wet;
  final bool here;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final (background, icon, foreground) = switch (tile) {
      MazeTile.wall => (AppColors.navy, AppIcons.wall, AppColors.onNavySurface),
      MazeTile.block => (
        AppColors.warningBackground,
        AppIcons.pollution,
        AppColors.warning,
      ),
      MazeTile.goal => (
        AppColors.riverMalacatos,
        AppIcons.waves,
        AppColors.navyDeep,
      ),
      MazeTile.start => (AppColors.tint, AppIcons.flood, AppColors.navy),
      MazeTile.open => (
        wet ? AppColors.riverMalacatos.withValues(alpha: 0.35) : AppColors.tint,
        wasBlock ? AppIcons.sewer : null,
        AppColors.teal,
      ),
    };
    final cell = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        border: Border.all(color: AppColors.surface, width: 0.5),
      ),
      alignment: Alignment.center,
      child: here
          ? GdrIconBadge(
              icon: AppIcons.drop,
              size: size * 0.78,
              background: AppColors.surface,
              foreground: AppColors.teal,
            )
          : icon == null
          ? null
          : Icon(icon, size: size * 0.5, color: foreground),
    );
    if (onTap == null) return ExcludeSemantics(child: cell);
    return GdrPressable(
      onTap: onTap,
      borderRadius: BorderRadius.zero,
      semanticLabel: tile == MazeTile.block
          ? 'Limpiar la alcantarilla tapada'
          : 'Mover el agua aquí',
      child: ExcludeSemantics(child: cell),
    );
  }
}

class _ArrowPad extends StatelessWidget {
  const _ArrowPad({required this.onMove});

  final ValueChanged<MazeDirection> onMove;

  @override
  Widget build(BuildContext context) {
    Widget arrow(MazeDirection direction, IconData icon) => _ArrowButton(
      icon: icon,
      label: 'Mover el agua ${direction.label}',
      onTap: () => onMove(direction),
    );
    return Column(
      children: [
        arrow(MazeDirection.up, AppIcons.arrowUp),
        const SizedBox(height: AppSpace.xs),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            arrow(MazeDirection.left, AppIcons.arrowLeft),
            const SizedBox(width: 64),
            arrow(MazeDirection.right, AppIcons.arrowRight),
          ],
        ),
        const SizedBox(height: AppSpace.xs),
        arrow(MazeDirection.down, AppIcons.arrowDown),
      ],
    );
  }
}

class _ArrowButton extends StatelessWidget {
  const _ArrowButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GdrPressable(
      onTap: onTap,
      semanticLabel: label,
      borderRadius: AppRadius.brLg,
      decoration: const BoxDecoration(
        color: AppColors.navy,
        borderRadius: AppRadius.brLg,
      ),
      child: SizedBox.square(
        dimension: 60,
        child: Icon(icon, color: AppColors.lime, size: 28),
      ),
    );
  }
}
