import 'dart:async';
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
/// se toca para sacarla; los peces, las hojas y las aves se dejan pasar. Se
/// juega contra reloj, con récord, o sin tiempo (ADR-0028). Panel de juego navy
/// con HUD (estándar §8.14) y objetos en círculos blancos (§6). Con "reducir
/// movimiento" el río se queda quieto, y el reloj se pausa si la app pasa a
/// segundo plano (plan §2.5).
class RiverCleanerView extends ConsumerStatefulWidget {
  const RiverCleanerView({
    super.key,
    required this.activityId,
    required this.config,
    required this.reward,
    required this.onSolved,
    required this.saving,
  });

  /// Para guardar el récord de esta actividad.
  final String activityId;
  final RiverCleanerConfig config;
  final int? reward;
  final VoidCallback onSolved;
  final bool saving;

  @override
  ConsumerState<RiverCleanerView> createState() => _RiverCleanerViewState();
}

class _RiverCleanerViewState extends ConsumerState<RiverCleanerView>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const _second = Duration(seconds: 1);

  /// Una vuelta completa del río: lento, para que tocar sea fácil.
  late final _flow = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  );
  Timer? _clock;
  String? _feedback;
  var _tone = FeedbackTone.neutral;

  /// El río empieza cuando la persona elige cómo jugar, no antes de que lea
  /// la consigna.
  var _started = false;
  var _foreground = true;

  /// La partida contra reloj que se acaba de terminar batió el récord.
  bool? _newRecord;

  RiverCleanerViewModel get _viewModel =>
      ref.read(riverCleanerViewModelProvider(widget.config).notifier);

  RiverCleanerPlay get _play =>
      ref.read(riverCleanerViewModelProvider(widget.config));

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
    _flow.dispose();
    super.dispose();
  }

  /// Pone en marcha o detiene el río y el reloj según la partida.
  void _sync() {
    final play = _play;
    final running = _started && _foreground && !play.isOver;
    final moving = running && !MediaQuery.disableAnimationsOf(context);
    if (moving && !_flow.isAnimating) {
      _flow.repeat();
    } else if (!moving && _flow.isAnimating) {
      _flow.stop();
    }
    final ticking = running && play.isTimed;
    if (ticking && _clock == null) {
      _clock = Timer.periodic(_second, (_) => _tick());
    } else if (!ticking && _clock != null) {
      _clock!.cancel();
      _clock = null;
    }
  }

  void _tick() {
    _viewModel.tick(_second);
    if (_play.isOver) _finish();
  }

  Future<void> _finish() async {
    _sync();
    final play = _play;
    if (!play.isTimed) return;
    // El último aviso ("Pierdes 3 segundos") ya no aplica.
    setState(() => _feedback = null);
    final isNew = await ref
        .read(cleanerRecordViewModelProvider(widget.activityId).notifier)
        .submit(play.collected);
    if (mounted) setState(() => _newRecord = isNew);
  }

  void _start(CleanerMode mode) {
    _viewModel.start(mode);
    setState(() {
      _started = true;
      _newRecord = null;
      _feedback = null;
    });
    _sync();
  }

  void _tap(int slot) {
    final item = _play.slots[slot];
    final result = _viewModel.tap(slot);
    final play = _play;
    setState(() {
      switch (result) {
        case CleanerTapResult.collected:
          _feedback = play.isTimed
              ? '¡Basura fuera del río! Llevas ${play.collected}.'
              : play.reachedGoal
              ? '¡Sacaste toda la basura!'
              : '¡Basura fuera del río! Van ${play.collected} de ${play.goal}.';
          _tone = FeedbackTone.good;
        case CleanerTapResult.letItPass:
          _feedback =
              '${item.name}: no es basura, es parte del río. Sigue su camino.';
          _tone = FeedbackTone.hint;
        case CleanerTapResult.penalized:
          _feedback =
              '${item.name}: es parte del río. Pierdes '
              '${widget.config.penalty.inSeconds} segundos.';
          _tone = FeedbackTone.hint;
        case CleanerTapResult.ignored:
          break;
      }
    });
    if (play.isOver) _finish();
  }

  @override
  Widget build(BuildContext context) {
    final play = ref.watch(riverCleanerViewModelProvider(widget.config));
    final best = ref
        .watch(cleanerRecordViewModelProvider(widget.activityId))
        .value;
    final timeLimit = widget.config.timeLimit;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GameProgressHeader(
          // Contra reloj se puede pasar la meta: se cuenta lo sacado.
          progressLabel: play.isTimed
              ? '${play.collected} basuras · meta ${play.goal}'
              : '${play.collected} de ${play.goal} basuras',
          completed: math.min(play.collected, play.goal),
          total: play.goal,
          reward: widget.reward,
        ),
        const SizedBox(height: AppSpace.block),
        _Hud(play: play, best: best),
        Stack(
          children: [
            _River(
              play: play,
              flow: _flow,
              onTap: !_started || play.isOver ? null : _tap,
            ),
            if (!_started)
              Positioned.fill(
                child: _StartPanel(
                  timeLimit: timeLimit,
                  onTimed: () => _start(CleanerMode.timed),
                  onRelaxed: () => _start(CleanerMode.relaxed),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpace.md),
        if (_feedback case final feedback?) GameFeedback(feedback, tone: _tone),
        const SizedBox(height: AppSpace.block),
        if (play.isComplete)
          GameSolvedPanel(
            message: _solvedMessage(play),
            explanation: widget.config.explanation,
            saving: widget.saving,
            onFinish: widget.onSolved,
          )
        else if (play.isOver)
          _TimeUp(
            play: play,
            onRetry: () => _start(CleanerMode.timed),
            onRelaxed: () => _start(CleanerMode.relaxed),
          )
        else if (!_started)
          InfoBox(
            title: 'Elige cómo jugar',
            message: timeLimit == null
                ? 'La basura que no tocas sigue dando vueltas hasta que la '
                      'saques.'
                : 'En el contrarreloj tienes ${timeLimit.inSeconds} segundos '
                      'y tocar un ser vivo te quita '
                      '${widget.config.penalty.inSeconds}. Sin tiempo, la '
                      'basura sigue dando vueltas hasta que la saques.',
          )
        else if (play.isTimed)
          InfoBox(
            title: 'Contrarreloj',
            message:
                'Saca al menos ${play.goal} basuras para completar el reto. '
                'Tocar un ser vivo te quita '
                '${widget.config.penalty.inSeconds} segundos.',
          )
        else
          const InfoBox(
            title: 'Sin tiempo',
            message:
                'La basura que no tocas sigue dando vueltas hasta que la '
                'saques. En un río de verdad, la limpieza se hace con equipo '
                'y en grupos organizados, sin meterse al agua.',
          ),
      ],
    );
  }

  String _solvedMessage(RiverCleanerPlay play) {
    if (!play.isTimed) return 'Sacaste ${play.goal} basuras del río.';
    final seconds = widget.config.timeLimit!.inSeconds;
    final record = _newRecord == true ? ' ¡Es tu nuevo récord!' : '';
    return 'Sacaste ${play.collected} basuras en $seconds segundos.$record';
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (timeLimit != null) ...[
                GdrButton(
                  label: 'Contrarreloj · ${timeLimit.inSeconds} s',
                  onPressed: onTimed,
                ),
                const SizedBox(height: AppSpace.md),
                GdrButton.secondary(label: 'Sin tiempo', onPressed: onRelaxed),
              ] else
                GdrButton(label: 'Empezar a limpiar', onPressed: onRelaxed),
            ],
          ),
        ),
      ),
    );
  }
}

/// Se acabó el tiempo sin llegar a la meta: otra vez, o sin tiempo.
class _TimeUp extends StatelessWidget {
  const _TimeUp({
    required this.play,
    required this.onRetry,
    required this.onRelaxed,
  });

  final RiverCleanerPlay play;
  final VoidCallback onRetry;
  final VoidCallback onRelaxed;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      InfoBox(
        tone: InfoBoxTone.warning,
        title: 'Se acabó el tiempo',
        message:
            'Sacaste ${play.collected} de ${play.goal}. Inténtalo otra vez '
            'o juega sin tiempo para completar el reto.',
      ),
      const SizedBox(height: AppSpace.block),
      GdrButton(label: 'Intentar otra vez', onPressed: onRetry),
      const SizedBox(height: AppSpace.md),
      GdrButton.secondary(label: 'Jugar sin tiempo', onPressed: onRelaxed),
    ],
  );
}

/// HUD del panel de juego: métricas en columnas, puntaje en lima (§8.14).
class _Hud extends StatelessWidget {
  const _Hud({required this.play, required this.best});

  final RiverCleanerPlay play;
  final int? best;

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
          // Cifras de ancho fijo: el contrarreloj cambia cada segundo y no
          // debe hacer bailar el texto.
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
    final best = this.best;
    final seconds = play.remaining.inSeconds;
    final (semantics, metrics) = play.isTimed
        ? (
            'Quedan $seconds segundos. Basura sacada: ${play.collected}. '
                'Récord: ${best ?? 'sin récord'}.',
            [
              metric('Tiempo', '$seconds s', AppColors.onDark),
              metric('Basura', '${play.collected}', AppColors.lime),
              metric('Récord', best == null ? '—' : '$best', AppColors.onDark),
            ],
          )
        : (
            'Basura sacada: ${play.collected} de ${play.goal}. '
                'Dejaste pasar: ${play.passed}.',
            [
              metric(
                'Basura sacada',
                '${play.collected}/${play.goal}',
                AppColors.lime,
              ),
              metric('Dejaste pasar', '${play.passed}', AppColors.onDark),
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
