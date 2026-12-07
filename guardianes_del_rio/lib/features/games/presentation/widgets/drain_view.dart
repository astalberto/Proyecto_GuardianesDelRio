import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_card.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/gdr_progress_bar.dart';
import '../../domain/entities/drain_play.dart';
import '../../domain/entities/game.dart';
import '../viewmodels/game_play_viewmodels.dart';
import 'game_widgets.dart';

/// Antes de que llegue al río (ADR-0038): un objeto baja por el desagüe y
/// hay que decidir a dónde va. Lo mal separado ensucia el agua del río, que
/// se ve en su medidor. Con tiempo, cada objeto llega al río si no se decide;
/// sin tiempo, espera. El reloj se pausa si la app pasa a segundo plano.
class DrainView extends ConsumerStatefulWidget {
  const DrainView({
    super.key,
    required this.config,
    required this.reward,
    required this.onSolved,
    required this.saving,
  });

  final DrainConfig config;
  final int? reward;
  final VoidCallback onSolved;
  final bool saving;

  @override
  ConsumerState<DrainView> createState() => _DrainViewState();
}

class _DrainViewState extends ConsumerState<DrainView>
    with WidgetsBindingObserver {
  static const _second = Duration(seconds: 1);

  Timer? _clock;

  /// Sin tiempo en el contenido no hay nada que elegir: se empieza directo.
  late var _started = widget.config.timePerCard == null;
  var _foreground = true;

  DrainViewModel get _viewModel =>
      ref.read(drainViewModelProvider(widget.config).notifier);

  DrainPlay get _play => ref.read(drainViewModelProvider(widget.config));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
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
    final play = _play;
    final ticking = _started && _foreground && play.isTimed && !play.answered;
    if (ticking && _clock == null) {
      _clock = Timer.periodic(_second, (_) {
        _viewModel.tick(_second);
        if (_play.answered) _sync();
      });
    } else if (!ticking && _clock != null) {
      _clock!.cancel();
      _clock = null;
    }
  }

  void _start(DrainMode mode) {
    _viewModel.start(mode);
    setState(() => _started = true);
    _sync();
  }

  void _choose(String categoryId) {
    _viewModel.choose(categoryId);
    _sync();
  }

  void _next() {
    _viewModel.next();
    _sync();
  }

  @override
  Widget build(BuildContext context) {
    final play = ref.watch(drainViewModelProvider(widget.config));
    final time = widget.config.timePerCard;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GameProgressHeader(
          progressLabel: 'Objeto ${play.index + 1} de ${play.total}',
          completed: play.decided,
          total: play.total,
          reward: widget.reward,
        ),
        const SizedBox(height: AppSpace.block),
        _RiverMeter(play: play),
        const SizedBox(height: AppSpace.block),
        if (!_started && time != null) ...[
          InfoBox(
            title: 'Elige cómo jugar',
            message:
                'Con tiempo, cada objeto llega al río en ${time.inSeconds} '
                'segundos si no decides. Sin tiempo, espera hasta que '
                'elijas.',
          ),
          const SizedBox(height: AppSpace.block),
          GameModeButtons(
            timedLabel: 'Con tiempo · ${time.inSeconds} s por objeto',
            onTimed: () => _start(DrainMode.timed),
            onRelaxed: () => _start(DrainMode.relaxed),
          ),
        ] else ...[
          _ItemCard(play: play),
          const SizedBox(height: AppSpace.block),
          if (!play.answered)
            CategoryButtons(
              categories: widget.config.categories,
              onChoose: _choose,
            )
          else ...[
            _OutcomePanel(config: widget.config, play: play),
            const SizedBox(height: AppSpace.block),
            if (play.isComplete)
              GameSolvedPanel(
                message:
                    'Separaste bien ${play.rightCount} de ${play.total} '
                    'objetos.',
                explanation: widget.config.explanation,
                saving: widget.saving,
                onFinish: widget.onSolved,
              )
            else
              GdrButton(
                label: 'Siguiente objeto',
                arrow: true,
                onPressed: _next,
              ),
          ],
        ],
      ],
    );
  }
}

/// El agua del río: limpia al empezar, baja con cada objeto mal separado.
class _RiverMeter extends StatelessWidget {
  const _RiverMeter({required this.play});

  final DrainPlay play;

  @override
  Widget build(BuildContext context) {
    final clean = play.total - play.pollutedCount;
    final label = play.pollutedCount == 0
        ? 'El agua del río está limpia'
        : 'Agua del río: ${play.pollutedCount} '
              '${play.pollutedCount == 1 ? 'objeto la ensució' : 'objetos la ensuciaron'}';
    return Container(
      padding: const EdgeInsets.all(AppSpace.lg),
      decoration: BoxDecoration(
        color: AppColors.navy,
        borderRadius: AppRadius.brXl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(AppIcons.waves, size: 20, color: AppColors.lime),
              const SizedBox(width: AppSpace.xs),
              Expanded(
                child: Text(
                  label,
                  style: AppText.label.copyWith(color: AppColors.onDark),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          GdrProgressBar(
            value: play.riverHealth,
            onDark: true,
            semanticLabel: 'Agua limpia: $clean de ${play.total}',
          ),
        ],
      ),
    );
  }
}

/// El objeto que baja por el desagüe y, con tiempo, cuánto le falta.
class _ItemCard extends StatelessWidget {
  const _ItemCard({required this.play});

  final DrainPlay play;

  @override
  Widget build(BuildContext context) {
    final time = play.config.timePerCard;
    final seconds = play.remaining.inSeconds;
    final showClock = play.isTimed && !play.answered && time != null;
    return GdrCard.hero(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'BAJA POR EL DESAGÜE',
            style: AppText.overline.copyWith(color: AppColors.lime),
          ),
          const SizedBox(height: AppSpace.sm),
          Row(
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    contentIcon(play.card.iconName),
                    size: 28,
                    color: AppColors.navy,
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    play.card.text,
                    style: AppText.titleCard.copyWith(color: AppColors.onDark),
                  ),
                ),
              ),
            ],
          ),
          if (showClock) ...[
            const SizedBox(height: AppSpace.md),
            Text(
              'Llega al río en $seconds s',
              style: AppText.helper.copyWith(
                color: AppColors.onDarkMuted,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: AppSpace.xs),
            GdrProgressBar(
              value: play.remaining.inMilliseconds / time.inMilliseconds,
              onDark: true,
              semanticLabel: 'Llega al río en $seconds segundos',
            ),
          ],
        ],
      ),
    );
  }
}

/// Qué pasó con el objeto, dónde iba y por qué, con su fuente.
class _OutcomePanel extends StatelessWidget {
  const _OutcomePanel({required this.config, required this.play});

  final DrainConfig config;
  final DrainPlay play;

  @override
  Widget build(BuildContext context) {
    final card = play.card;
    final correct = config.category(card.answer)!.label;
    final (message, tone) = switch (play.outcome!) {
      DrainOutcome.right => (
        '¡Bien separado! Va en «$correct».',
        FeedbackTone.good,
      ),
      DrainOutcome.wrong => (
        'Elegiste «${config.category(play.answer!)!.label}», pero va en '
            '«$correct».',
        FeedbackTone.hint,
      ),
      DrainOutcome.reachedRiver => (
        '¡Llegó al río! Iba en «$correct».',
        FeedbackTone.hint,
      ),
    };
    final sourceLabel = card.sourceLabel;
    return GdrCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GameFeedback(message, tone: tone),
          const SizedBox(height: AppSpace.sm),
          Text(card.explanation, style: AppText.body),
          if (sourceLabel != null) ...[
            const SizedBox(height: AppSpace.sm),
            SourceNote(sourceLabel, url: card.sourceUrl),
          ],
        ],
      ),
    );
  }
}
