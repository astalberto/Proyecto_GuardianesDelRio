import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/gdr_pressable.dart';
import '../../domain/entities/bridge_play.dart';
import '../../domain/entities/game.dart';
import '../viewmodels/game_play_viewmodels.dart';
import 'game_widgets.dart';

/// Destapa el puente (ADR-0044): se arrastra lo que tapa cada arco a su
/// sitio, la basura al contenedor y lo que es del río, río abajo. Al vaciar
/// un arco el agua vuelve a pasar y su nivel baja. Sin reloj.
///
/// Quien no puede arrastrar (o usa el lector de pantalla) toca el objeto y
/// después el sitio.
class BridgeView extends ConsumerStatefulWidget {
  const BridgeView({
    super.key,
    required this.config,
    required this.reward,
    required this.onSolved,
    required this.saving,
  });

  final BridgeConfig config;
  final int? reward;
  final VoidCallback onSolved;
  final bool saving;

  @override
  ConsumerState<BridgeView> createState() => _BridgeViewState();
}

class _BridgeViewState extends ConsumerState<BridgeView> {
  /// El arco cuyo objeto se eligió con un toque.
  int? _selected;
  String? _feedback;
  var _tone = FeedbackTone.neutral;

  BridgePlay get _play => ref.read(bridgeViewModelProvider(widget.config));

  void _select(int arch) {
    final item = _play.topOf(arch);
    if (item == null) return;
    setState(() {
      _selected = _selected == arch ? null : arch;
      _feedback = _selected == null ? null : '${item.name}: ¿a dónde va?';
      _tone = FeedbackTone.neutral;
    });
  }

  /// Al arrastrar, dice qué es: el ícono solo no siempre se entiende.
  void _dragStarted(int arch) {
    final item = _play.topOf(arch);
    if (item == null) return;
    setState(() {
      _selected = null;
      _feedback = '${item.name}: ¿a dónde va?';
      _tone = FeedbackTone.neutral;
    });
  }

  void _drop(int arch, BridgeTarget target) {
    final item = _play.topOf(arch);
    if (item == null) return;
    final result = ref
        .read(bridgeViewModelProvider(widget.config).notifier)
        .drop(arch, target);
    final opened = _play.topOf(arch) == null;
    setState(() {
      _selected = null;
      switch (result) {
        case BridgeDropResult.placed:
          _feedback = opened
              ? '¡Arco libre! El agua vuelve a pasar por ahí.'
              : item.isTrash
              ? '${item.name}: al contenedor. El agua empieza a bajar.'
              : '${item.name}: sigue su camino río abajo.';
          _tone = FeedbackTone.good;
        case BridgeDropResult.wrongPlace:
          _feedback = item.isTrash
              ? '${item.name}: es basura. Si va río abajo, taparía el '
                    'próximo puente.'
              : '${item.name}: es parte del río. Déjalo seguir río abajo.';
          _tone = FeedbackTone.hint;
        case BridgeDropResult.ignored:
          break;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final play = ref.watch(bridgeViewModelProvider(widget.config));
    final sourceLabel = widget.config.sourceLabel;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GameProgressHeader(
          progressLabel:
              '${play.openArches} de ${BridgeConfig.arches} arcos libres',
          completed: play.moved,
          total: play.total,
          reward: widget.reward,
        ),
        const SizedBox(height: AppSpace.block),
        ClipRRect(
          borderRadius: AppRadius.brXl,
          child: ColoredBox(
            color: AppColors.navyDeep,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Jam(
                  play: play,
                  selected: _selected,
                  onSelect: _select,
                  onDragStarted: _dragStarted,
                ),
                _BridgeBand(play: play),
                Padding(
                  padding: const EdgeInsets.all(AppSpace.md),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final target in BridgeTarget.values) ...[
                          if (target != BridgeTarget.values.first)
                            const SizedBox(width: AppSpace.md),
                          Expanded(
                            child: _TargetBox(
                              target: target,
                              count: target == BridgeTarget.container
                                  ? play.collected
                                  : play.released,
                              waiting: _selected != null,
                              onDrop: (arch) => _drop(arch, target),
                              onTap: _selected == null
                                  ? null
                                  : () => _drop(_selected!, target),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpace.md),
        if (_feedback case final feedback?) GameFeedback(feedback, tone: _tone),
        const SizedBox(height: AppSpace.block),
        if (play.isComplete)
          GameSolvedPanel(
            message:
                'Los ${BridgeConfig.arches} arcos están libres: sacaste '
                '${play.collected} basuras y el agua volvió a su nivel.'
                '${play.mistakes == 0 ? ' ¡Y sin equivocarte!' : ''}',
            explanation: widget.config.explanation,
            saving: widget.saving,
            onFinish: widget.onSolved,
          )
        else
          const InfoBox(
            title: 'Sin apuro',
            message:
                'También puedes tocar un objeto y después su sitio. En un '
                'río de verdad, los tapones los limpian equipos con '
                'protección, nunca desde el puente ni dentro del agua.',
          ),
        if (sourceLabel != null) ...[
          const SizedBox(height: AppSpace.md),
          SourceNote(sourceLabel),
        ],
      ],
    );
  }
}

/// Lo que tapa los arcos, con el agua represada detrás.
class _Jam extends StatelessWidget {
  const _Jam({
    required this.play,
    required this.selected,
    required this.onSelect,
    required this.onDragStarted,
  });

  static const _overlap = 44.0;

  final BridgePlay play;
  final int? selected;
  final ValueChanged<int> onSelect;
  final ValueChanged<int> onDragStarted;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final tallest = (play.total / BridgeConfig.arches).ceil();
    final height = _ItemToken.size + _overlap * (tallest - 1) + AppSpace.md * 2;
    return Semantics(
      label:
          'Agua represada: ${(play.waterLevel * 100).round()} por ciento. '
          'Quedan ${play.total - play.moved} cosas en el puente.',
      child: SizedBox(
        height: height,
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            // El agua nunca desaparece: al final queda el nivel normal.
            AnimatedContainer(
              duration: still
                  ? Duration.zero
                  : const Duration(milliseconds: 260),
              height: height * (0.2 + 0.8 * play.waterLevel),
              color: AppColors.riverZamora,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var arch = 0; arch < BridgeConfig.arches; arch++)
                    Expanded(child: _pile(arch)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// La pila de un arco: lo de encima se mueve; lo de abajo se ve apagado.
  Widget _pile(int arch) {
    final pile = play.piles[arch];
    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        for (var i = pile.length - 1; i >= 0; i--)
          Positioned(
            bottom: (pile.length - 1 - i) * _overlap,
            child: i > 0
                ? ExcludeSemantics(child: _ItemToken(pile[i], buried: true))
                : _DraggableItem(
                    key: ValueKey('bridge-arch-$arch'),
                    arch: arch,
                    item: pile[i],
                    selected: selected == arch,
                    onTap: () => onSelect(arch),
                    onDragStarted: () => onDragStarted(arch),
                  ),
          ),
      ],
    );
  }
}

class _DraggableItem extends StatelessWidget {
  const _DraggableItem({
    super.key,
    required this.arch,
    required this.item,
    required this.selected,
    required this.onTap,
    required this.onDragStarted,
  });

  final int arch;
  final RiverItem item;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onDragStarted;

  @override
  Widget build(BuildContext context) => Draggable<int>(
    data: arch,
    maxSimultaneousDrags: 1,
    onDragStarted: onDragStarted,
    feedback: _ItemToken(item, selected: true),
    childWhenDragging: _ItemToken(item, buried: true),
    child: GdrPressable(
      onTap: onTap,
      semanticLabel:
          '${item.name}, arco ${arch + 1}'
          '${selected ? ', elegido' : ''}',
      borderRadius: AppRadius.brPill,
      pressedScale: 0.95,
      child: _ItemToken(item, selected: selected),
    ),
  );
}

class _ItemToken extends StatelessWidget {
  const _ItemToken(this.item, {this.selected = false, this.buried = false});

  static const size = 60.0;

  final RiverItem item;
  final bool selected;
  final bool buried;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: buried ? AppColors.onDarkMuted : AppColors.surface,
      shape: BoxShape.circle,
      border: Border.all(
        color: selected ? AppColors.lime : AppColors.navyDeep,
        width: selected ? 4 : 2,
      ),
    ),
    child: Icon(contentIcon(item.iconName), size: 28, color: AppColors.navy),
  );
}

/// El puente y el estado de cada arco, con ícono y palabra.
class _BridgeBand extends StatelessWidget {
  const _BridgeBand({required this.play});

  final BridgePlay play;

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      color: AppColors.navy,
      border: Border(top: BorderSide(color: AppColors.lime, width: 3)),
    ),
    padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
    child: Row(
      children: [
        for (var arch = 0; arch < BridgeConfig.arches; arch++)
          Expanded(child: _arch(arch + 1, isOpen: play.piles[arch].isEmpty)),
      ],
    ),
  );

  Widget _arch(int number, {required bool isOpen}) => Semantics(
    label: 'Arco $number: ${isOpen ? 'libre' : 'tapado'}',
    child: ExcludeSemantics(
      child: Column(
        children: [
          Icon(
            isOpen ? AppIcons.waves : AppIcons.bridge,
            size: 22,
            color: isOpen ? AppColors.lime : AppColors.onDarkMuted,
          ),
          Text(
            isOpen ? 'Libre' : 'Tapado',
            style: AppText.label.copyWith(
              color: isOpen ? AppColors.lime : AppColors.onDark,
            ),
          ),
        ],
      ),
    ),
  );
}

/// Un sitio donde soltar. Se marca al pasar algo por encima o al tener un
/// objeto elegido.
class _TargetBox extends StatelessWidget {
  const _TargetBox({
    required this.target,
    required this.count,
    required this.waiting,
    required this.onDrop,
    required this.onTap,
  });

  final BridgeTarget target;
  final int count;
  final bool waiting;
  final ValueChanged<int> onDrop;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final (label, hint, icon) = switch (target) {
      BridgeTarget.container => (
        'Contenedor',
        'La basura',
        AppIcons.riverCleaner,
      ),
      BridgeTarget.downstream => ('Río abajo', 'Del río', AppIcons.waves),
    };
    return DragTarget<int>(
      key: ValueKey('bridge-target-${target.name}'),
      onAcceptWithDetails: (details) => onDrop(details.data),
      builder: (context, hovering, _) {
        final active = hovering.isNotEmpty || waiting;
        return GdrPressable(
          onTap: onTap,
          semanticLabel: '$label. $hint. Van $count.',
          borderRadius: AppRadius.brLg,
          decoration: BoxDecoration(
            color: hovering.isNotEmpty
                ? AppColors.onNavySurface
                : AppColors.onNavyDeepSurface,
            borderRadius: AppRadius.brLg,
            border: Border.all(
              color: active ? AppColors.lime : AppColors.onDarkMuted,
              width: 2,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.md),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 28, color: AppColors.lime),
                const SizedBox(height: AppSpace.xs),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: AppText.label.copyWith(color: AppColors.onDark),
                ),
                Text(
                  '$hint: $count',
                  textAlign: TextAlign.center,
                  style: AppText.helper.copyWith(color: AppColors.onDarkMuted),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
