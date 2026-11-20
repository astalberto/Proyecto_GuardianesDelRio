import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/gdr_pressable.dart';
import '../../domain/entities/game.dart';
import '../../domain/entities/river_cleaner_play.dart';
import '../viewmodels/game_play_viewmodels.dart';
import 'game_widgets.dart';

/// Limpiador de Ríos (wireframe, estándar §13): la basura baja por el río y
/// se toca para sacarla; los peces, las hojas y las aves se dejan pasar.
/// Panel de juego navy con HUD (estándar §8.14) y objetos en círculos blancos
/// (§6). Con "reducir movimiento" el río se queda quieto.
class RiverCleanerView extends ConsumerStatefulWidget {
  const RiverCleanerView({
    super.key,
    required this.config,
    required this.reward,
    required this.onSolved,
    required this.saving,
  });

  final RiverCleanerConfig config;
  final int? reward;
  final VoidCallback onSolved;
  final bool saving;

  @override
  ConsumerState<RiverCleanerView> createState() => _RiverCleanerViewState();
}

class _RiverCleanerViewState extends ConsumerState<RiverCleanerView>
    with SingleTickerProviderStateMixin {
  /// Una vuelta completa del río: lento, para que tocar sea fácil.
  late final _flow = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  );
  String? _feedback;
  var _tone = FeedbackTone.neutral;

  /// El río empieza a moverse cuando el niño lo pide, no antes de que lea
  /// la consigna.
  var _started = false;

  RiverCleanerViewModel get _viewModel =>
      ref.read(riverCleanerViewModelProvider(widget.config).notifier);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncFlow(ref.read(riverCleanerViewModelProvider(widget.config)));
  }

  void _syncFlow(RiverCleanerPlay play) {
    final still =
        !_started || MediaQuery.disableAnimationsOf(context) || play.isComplete;
    if (still && _flow.isAnimating) {
      _flow.stop();
    } else if (!still && !_flow.isAnimating) {
      _flow.repeat();
    }
  }

  @override
  void dispose() {
    _flow.dispose();
    super.dispose();
  }

  void _tap(int slot) {
    final item = ref
        .read(riverCleanerViewModelProvider(widget.config))
        .slots[slot];
    final result = _viewModel.tap(slot);
    final play = ref.read(riverCleanerViewModelProvider(widget.config));
    setState(() {
      switch (result) {
        case CleanerTapResult.collected:
          _feedback = play.isComplete
              ? '¡Sacaste toda la basura!'
              : '¡Muy bien, basura fuera del río! '
                    'Van ${play.collected} de ${play.goal}.';
          _tone = FeedbackTone.good;
        case CleanerTapResult.letItPass:
          _feedback =
              '${item.name}: no es basura, es parte del río. Sigue su camino.';
          _tone = FeedbackTone.hint;
        case CleanerTapResult.ignored:
          break;
      }
      _syncFlow(play);
    });
  }

  void _start() => setState(() {
    _started = true;
    _syncFlow(ref.read(riverCleanerViewModelProvider(widget.config)));
  });

  @override
  Widget build(BuildContext context) {
    final play = ref.watch(riverCleanerViewModelProvider(widget.config));
    // Sin movimiento no hace falta empezar: el río ya está quieto.
    final waiting = !_started && !MediaQuery.disableAnimationsOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GameProgressHeader(
          progressLabel: '${play.collected} de ${play.goal} basuras',
          completed: play.collected,
          total: play.goal,
          reward: widget.reward,
        ),
        const SizedBox(height: AppSpace.block),
        _Hud(collected: play.collected, goal: play.goal, passed: play.passed),
        Stack(
          children: [
            _River(
              play: play,
              flow: _flow,
              onTap: play.isComplete || waiting ? null : _tap,
            ),
            if (waiting)
              Positioned.fill(
                child: ColoredBox(
                  color: AppColors.navyDeep.withValues(alpha: 0.6),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpace.xxl),
                      child: GdrButton(
                        label: 'Empezar a limpiar',
                        onPressed: _start,
                      ),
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
            message: 'Sacaste ${play.goal} basuras del río.',
            explanation: widget.config.explanation,
            saving: widget.saving,
            onFinish: widget.onSolved,
          )
        else
          const InfoBox(
            title: 'Sin prisa',
            message:
                'No hay tiempo ni vidas: la basura que no tocas sigue dando '
                'vueltas hasta que la saques. En el río de verdad, la basura '
                'la sacan personas adultas con equipo.',
          ),
      ],
    );
  }
}

/// HUD del panel de juego: métricas en columnas, puntaje en lima (§8.14).
class _Hud extends StatelessWidget {
  const _Hud({
    required this.collected,
    required this.goal,
    required this.passed,
  });

  final int collected;
  final int goal;
  final int passed;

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
          Text(value, style: AppText.titleFeature.copyWith(color: color)),
        ],
      ),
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
        label: 'Basura sacada: $collected de $goal. Dejaste pasar: $passed.',
        child: ExcludeSemantics(
          child: Row(
            children: [
              metric('Basura sacada', '$collected/$goal', AppColors.lime),
              metric('Dejaste pasar', '$passed', AppColors.onDark),
            ],
          ),
        ),
      ),
    );
  }
}

class _River extends StatelessWidget {
  const _River({required this.play, required this.flow, required this.onTap});

  static const _height = 360.0;
  static const _itemSize = 64.0;

  final RiverCleanerPlay play;
  final Animation<double> flow;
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
            return AnimatedBuilder(
              animation: flow,
              builder: (context, _) => Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _WavesPainter(still ? 0 : flow.value),
                    ),
                  ),
                  for (var slot = 0; slot < play.slots.length; slot++)
                    _positioned(slot, width, still ? null : flow.value),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  /// Tres carriles; dos objetos por carril, a media vuelta de distancia. Con
  /// el río quieto ([time] `null`) todos quedan dentro del panel; en
  /// movimiento entran por arriba y salen por abajo.
  Widget _positioned(int slot, double width, double? time) {
    final lane = slot % 3;
    final phase = (slot ~/ 3) * 0.5 + lane * 0.17;
    final top = time == null
        ? phase * (_height - _itemSize)
        : ((time + phase + 0.15) % 1) * (_height + _itemSize) - _itemSize;
    final left = width * (0.2 + lane * 0.3) - _itemSize / 2;
    final item = play.slots[slot];
    final onTap = this.onTap;
    return Positioned(
      key: ValueKey('river-slot-$slot'),
      left: left,
      top: top,
      child: GdrPressable(
        onTap: onTap == null ? null : () => onTap(slot),
        semanticLabel: item.name,
        borderRadius: AppRadius.brPill,
        pressedScale: 0.9,
        decoration: const BoxDecoration(
          color: AppColors.surface,
          shape: BoxShape.circle,
        ),
        child: SizedBox.square(
          dimension: _itemSize,
          child: Icon(
            contentIcon(item.iconName),
            size: 30,
            color: AppColors.navy,
          ),
        ),
      ),
    );
  }
}

/// Olas estilizadas sobre el fondo navy (ilustración de juego, estándar §6).
class _WavesPainter extends CustomPainter {
  _WavesPainter(this.time);

  final double time;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.navyDeep);
    final wave = Paint()
      ..color = AppColors.onNavyDeepSurface
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    const spacing = 48.0;
    final shift = time * spacing;
    for (var y = -spacing + shift; y < size.height + spacing; y += spacing) {
      final path = Path()..moveTo(0, y);
      for (var x = 0.0; x <= size.width; x += 8) {
        path.lineTo(x, y + math.sin(x / 28) * 5);
      }
      canvas.drawPath(path, wave);
    }
  }

  @override
  bool shouldRepaint(_WavesPainter oldDelegate) => oldDelegate.time != time;
}
