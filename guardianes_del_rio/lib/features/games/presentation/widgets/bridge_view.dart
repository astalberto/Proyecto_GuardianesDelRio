import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/gdr_pressable.dart';
import '../../domain/entities/bridge_play.dart';
import '../../domain/entities/game.dart';
import '../viewmodels/game_play_viewmodels.dart';
import 'game_widgets.dart';

/// Destapa el puente (ADR-0038): la basura baja por tres carriles hacia un
/// puente; lo que no se saca se atora y llena el tapón, y con el tapón lleno
/// el río se desborda ("efecto represa" del periódico). Los peces, las hojas
/// y las aves pasan por debajo. Panel de juego navy con HUD (estándar §8.14).
///
/// El río avanza a pasos de [_step]. Con movimiento, cada paso se anima; con
/// "reducir movimiento", los objetos avanzan de a saltos de un segundo, sin
/// animación. El reloj se pausa si la app pasa a segundo plano (plan §2.5).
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

class _BridgeViewState extends ConsumerState<BridgeView>
    with WidgetsBindingObserver {
  Timer? _clock;
  Duration? _clockStep;
  String? _feedback;
  var _tone = FeedbackTone.neutral;
  var _started = false;
  var _foreground = true;

  BridgeViewModel get _viewModel =>
      ref.read(bridgeViewModelProvider(widget.config).notifier);

  BridgePlay get _play => ref.read(bridgeViewModelProvider(widget.config));

  /// Cada cuánto avanza el río: seguido con movimiento, de a segundos sin él.
  Duration get _step => MediaQuery.disableAnimationsOf(context)
      ? const Duration(seconds: 1)
      : const Duration(milliseconds: 200);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _sync();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clock?.cancel();
    super.dispose();
  }

  void _sync() {
    final running = _started && _foreground && !_play.isOver;
    final step = _step;
    if (running && (_clock == null || _clockStep != step)) {
      _clock?.cancel();
      _clockStep = step;
      _clock = Timer.periodic(step, (_) => _tick(step));
    } else if (!running && _clock != null) {
      _clock!.cancel();
      _clock = null;
    }
  }

  void _tick(Duration step) {
    final before = _play.stuck;
    _viewModel.tick(step);
    final play = _play;
    if (play.stuck > before) {
      setState(() {
        _feedback = play.isTimed
            ? 'Se atoró basura en el puente: el tapón va en '
                  '${play.stuck} de ${play.capacity}.'
            : 'Se atoró basura en el puente. Sin tiempo, el río no se '
                  'desborda: sigue sacando.';
        _tone = FeedbackTone.hint;
      });
    }
    if (play.isOver) _finish();
  }

  void _finish() {
    _sync();
    setState(() => _feedback = null);
  }

  void _start(BridgeMode mode) {
    _viewModel.start(mode);
    setState(() {
      _started = true;
      _feedback = null;
    });
    _sync();
  }

  void _tap(int index) {
    final item = _play.items[index].item;
    final result = _viewModel.tap(index);
    final play = _play;
    setState(() {
      switch (result) {
        case BridgeTapResult.collected:
          _feedback = play.isTimed
              ? '¡Basura fuera antes del puente! Llevas ${play.collected}.'
              : '¡Basura fuera! Van ${play.collected} de ${play.goal}.';
          _tone = FeedbackTone.good;
        case BridgeTapResult.letItPass:
          _feedback =
              '${item.name}: es parte del río y pasa por debajo del puente. '
              'Déjalo seguir.';
          _tone = FeedbackTone.hint;
        case BridgeTapResult.ignored:
          break;
      }
    });
    if (play.isOver) _finish();
  }

  @override
  Widget build(BuildContext context) {
    final play = ref.watch(bridgeViewModelProvider(widget.config));
    final timeLimit = widget.config.timeLimit;
    final sourceLabel = widget.config.sourceLabel;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GameProgressHeader(
          progressLabel: play.isTimed
              ? 'Aguanta ${timeLimit!.inSeconds} s sin que se desborde'
              : '${play.collected} de ${play.goal} basuras',
          completed: play.isTimed
              ? timeLimit!.inSeconds - play.remaining.inSeconds
              : math.min(play.collected, play.goal),
          total: play.isTimed ? timeLimit!.inSeconds : play.goal,
          reward: widget.reward,
        ),
        const SizedBox(height: AppSpace.block),
        _Hud(play: play),
        Stack(
          children: [
            _River(
              play: play,
              step: _clockStep ?? _step,
              onTap: !_started || play.isOver ? null : _tap,
            ),
            if (!_started)
              Positioned.fill(
                child: _StartPanel(
                  timeLimit: timeLimit,
                  onTimed: () => _start(BridgeMode.timed),
                  onRelaxed: () => _start(BridgeMode.relaxed),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpace.md),
        if (_feedback case final feedback?) GameFeedback(feedback, tone: _tone),
        const SizedBox(height: AppSpace.block),
        if (play.isComplete)
          GameSolvedPanel(
            message: play.isTimed
                ? 'Aguantaste ${timeLimit!.inSeconds} segundos: sacaste '
                      '${play.collected} basuras y el río no se desbordó.'
                : 'Sacaste ${play.goal} basuras antes del puente.',
            explanation: widget.config.explanation,
            saving: widget.saving,
            onFinish: widget.onSolved,
          )
        else if (play.isOver)
          _Overflowed(
            play: play,
            onRetry: () => _start(BridgeMode.timed),
            onRelaxed: () => _start(BridgeMode.relaxed),
          )
        else if (!_started)
          InfoBox(
            title: 'Elige cómo jugar',
            message: timeLimit == null
                ? 'Saca ${widget.config.goal} basuras antes de que lleguen '
                      'al puente.'
                : 'Contra reloj, aguanta ${timeLimit.inSeconds} segundos: si '
                      '${widget.config.capacity} basuras se atoran en el '
                      'puente, el río se desborda. Sin tiempo, el río va más '
                      'lento y no se desborda.',
          )
        else
          InfoBox(
            title: play.isTimed ? 'Contrarreloj' : 'Sin tiempo',
            message: play.isTimed
                ? 'Si ${play.capacity} basuras se atoran en el puente, el río '
                      'se desborda. Los seres vivos pasan por debajo: déjalos '
                      'seguir.'
                : 'Saca ${play.goal} basuras. En un río de verdad, los '
                      'tapones los limpian equipos con protección, nunca desde '
                      'el puente ni dentro del agua.',
          ),
        if (sourceLabel != null) ...[
          const SizedBox(height: AppSpace.md),
          SourceNote(sourceLabel),
        ],
      ],
    );
  }
}

/// Antes de empezar: cómo se quiere jugar.
class _StartPanel extends StatelessWidget {
  const _StartPanel({
    required this.timeLimit,
    required this.onTimed,
    required this.onRelaxed,
  });

  final Duration? timeLimit;
  final VoidCallback onTimed;
  final VoidCallback onRelaxed;

  @override
  Widget build(BuildContext context) {
    final timeLimit = this.timeLimit;
    return ColoredBox(
      color: AppColors.navyDeep.withValues(alpha: 0.7),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.xxl),
          child: timeLimit == null
              ? GdrButton(label: 'Empezar', onPressed: onRelaxed)
              : GameModeButtons(
                  timedLabel: 'Contrarreloj · ${timeLimit.inSeconds} s',
                  onTimed: onTimed,
                  onRelaxed: onRelaxed,
                ),
        ),
      ),
    );
  }
}

/// El tapón se llenó y el río se desbordó: otra vez, o sin tiempo.
class _Overflowed extends StatelessWidget {
  const _Overflowed({
    required this.play,
    required this.onRetry,
    required this.onRelaxed,
  });

  final BridgePlay play;
  final VoidCallback onRetry;
  final VoidCallback onRelaxed;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      InfoBox(
        tone: InfoBoxTone.warning,
        title: 'El río se desbordó',
        message:
            'Se atoraron ${play.stuck} basuras en el puente y el agua se '
            'salió antes de él, como pasa en Loja en una tormenta. Sacaste '
            '${play.collected}. Inténtalo otra vez o juega sin tiempo.',
      ),
      const SizedBox(height: AppSpace.block),
      GdrButton(label: 'Intentar otra vez', onPressed: onRetry),
      const SizedBox(height: AppSpace.md),
      GdrButton.secondary(label: 'Jugar sin tiempo', onPressed: onRelaxed),
    ],
  );
}

/// HUD del panel de juego: métricas en columnas (§8.14). El tapón cambia a
/// advertencia cuando le falta uno para desbordarse.
class _Hud extends StatelessWidget {
  const _Hud({required this.play});

  final BridgePlay play;

  @override
  Widget build(BuildContext context) {
    Widget metric(String label, String value, Color color) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: AppText.overline.copyWith(color: AppColors.onDarkMuted),
          ),
          Text(
            value,
            style: AppText.titleFeature.copyWith(
              color: color,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
    final seconds = play.remaining.inSeconds;
    final (semantics, metrics) = play.isTimed
        ? (
            'Quedan $seconds segundos. Basura sacada: ${play.collected}. '
                'Tapón: ${play.stuck} de ${play.capacity}.',
            [
              metric('Tiempo', '$seconds s', AppColors.onDark),
              metric('Basura', '${play.collected}', AppColors.lime),
              metric(
                'Tapón',
                '${play.stuck}/${play.capacity}',
                AppColors.onDark,
              ),
            ],
          )
        : (
            'Basura sacada: ${play.collected} de ${play.goal}. '
                'Atorada en el puente: ${play.stuck}.',
            [
              metric(
                'Basura sacada',
                '${play.collected}/${play.goal}',
                AppColors.lime,
              ),
              metric('Atorada', '${play.stuck}', AppColors.onDark),
            ],
          );
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.lg,
        vertical: AppSpace.md,
      ),
      decoration: const BoxDecoration(
        color: AppColors.navy,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      child: Semantics(
        label: semantics,
        child: ExcludeSemantics(child: Row(children: metrics)),
      ),
    );
  }
}

class _River extends StatelessWidget {
  const _River({required this.play, required this.step, required this.onTap});

  static const _height = 380.0;
  static const _bridgeHeight = 56.0;
  static const _itemSize = 60.0;

  final BridgePlay play;
  final Duration step;
  final ValueChanged<int>? onTap;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(
        bottom: Radius.circular(AppRadius.xl),
      ),
      child: SizedBox(
        height: _height,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            const travel = _height - _bridgeHeight;
            return Stack(
              children: [
                const Positioned.fill(
                  child: ColoredBox(color: AppColors.navyDeep),
                ),
                for (var index = 0; index < play.items.length; index++)
                  _item(index, width, travel, still),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: _bridgeHeight,
                  child: _Bridge(play: play),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Tres carriles. Lo que todavía no entra queda arriba, fuera del panel,
  /// y lo que llega al puente pasa por debajo de él.
  Widget _item(int index, double width, double travel, bool still) {
    final drifting = play.items[index];
    final top = drifting.progress.clamp(-0.5, 1.0) * travel - _itemSize / 2;
    final left = width * (0.2 + drifting.lane * 0.3) - _itemSize / 2;
    final onTap = this.onTap;
    final child = GdrPressable(
      onTap: onTap == null || !drifting.visible ? null : () => onTap(index),
      semanticLabel: drifting.visible ? drifting.item.name : null,
      borderRadius: AppRadius.brPill,
      pressedScale: 0.9,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        shape: BoxShape.circle,
      ),
      child: SizedBox.square(
        dimension: _itemSize,
        child: Icon(
          contentIcon(drifting.item.iconName),
          size: 28,
          color: AppColors.navy,
        ),
      ),
    );
    // Lo que entra de nuevo es otro objeto (otra clave): no se anima desde el
    // puente hasta arriba.
    final key = ValueKey('bridge-item-${drifting.id}');
    return still
        ? Positioned(key: key, left: left, top: top, child: child)
        : AnimatedPositioned(
            key: key,
            duration: step,
            left: left,
            top: top,
            child: child,
          );
  }
}

/// El puente, con la basura atorada en él.
class _Bridge extends StatelessWidget {
  const _Bridge({required this.play});

  final BridgePlay play;

  @override
  Widget build(BuildContext context) {
    final shown = math.min(play.stuck, play.isTimed ? play.capacity : 6);
    final almost = play.isTimed && play.stuck >= play.capacity - 1;
    return ExcludeSemantics(
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.navy,
          border: Border(top: BorderSide(color: AppColors.lime, width: 3)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
        child: Row(
          children: [
            const Icon(AppIcons.bridge, size: 22, color: AppColors.lime),
            const SizedBox(width: AppSpace.xs),
            Text(
              'Puente',
              style: AppText.label.copyWith(color: AppColors.onDark),
            ),
            const Spacer(),
            for (var i = 0; i < shown; i++)
              Padding(
                padding: const EdgeInsets.only(left: AppSpace.xxs),
                child: Icon(
                  AppIcons.debris,
                  size: 18,
                  color: almost ? AppColors.lime : AppColors.onDarkMuted,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
