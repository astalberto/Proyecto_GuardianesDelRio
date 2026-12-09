import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/core_providers.dart';
import '../../../../core/domain/events/progress_event.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/reward_widgets.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/game.dart';
import '../../domain/usecases/game_activity_usecases.dart';
import '../viewmodels/game_activity_viewmodel.dart';
import '../viewmodels/game_play_viewmodels.dart';
import '../widgets/bridge_view.dart';
import '../widgets/classify_view.dart';
import '../widgets/crossword_view.dart';
import '../widgets/drain_view.dart';
import '../widgets/estimate_view.dart';
import '../widgets/river_cleaner_view.dart';
import '../widgets/riverbank_view.dart';
import '../widgets/word_search_view.dart';

/// Un reto (estándar §13, "Minijuego"; ADR-0028): la mecánica de la actividad
/// y, al terminar, su resultado con las Gotas XP que decidió el backend.
class GamePlayScreen extends ConsumerWidget {
  const GamePlayScreen({super.key, required this.activityId});

  final String activityId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activity = ref.watch(gameActivityViewModelProvider(activityId));
    final content = activity.value?.content;
    return GdrScreen(
      children: [
        ScreenHeader(
          backLabel: 'Retos',
          backLocation: AppRoutes.play,
          overline: content == null ? 'Reto' : _overline(content),
          title: content?.activity.title ?? 'Reto',
          description: content?.activity.instructions,
        ),
        AsyncValueView(
          value: activity,
          onRetry: () =>
              ref.invalidate(gameActivityViewModelProvider(activityId)),
          exitLabel: 'Volver a los Retos',
          exitLocation: AppRoutes.play,
          data: (state) => state.isFinished
              ? _GameResult(activityId: activityId, state: state)
              : _GameBoard(activityId: activityId, state: state),
        ),
      ],
    );
  }

  static String _overline(GameActivityContent content) {
    final zone = content.game.zone;
    final type = content.activity.type.label;
    return zone == null ? type : '${zone.label} · $type';
  }
}

class _GameBoard extends ConsumerWidget {
  const _GameBoard({required this.activityId, required this.state});

  final String activityId;
  final GameActivityState state;

  Future<void> _save(BuildContext context, WidgetRef ref) async {
    final saved = await ref
        .read(gameActivityViewModelProvider(activityId).notifier)
        .complete();
    if (saved || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'No pudimos guardar tu resultado. Inténtalo otra vez en un momento.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reward = ref.watch(
      progressRulesProvider.select(
        (rules) => rules.value?.pointsByEvent[ProgressEventType.gameCompleted],
      ),
    );
    void onSolved() => _save(context, ref);
    final saving = state.saving;
    return switch (state.content.activity.config) {
      final WordSearchConfig config => WordSearchView(
        config: config,
        reward: reward,
        onSolved: onSolved,
        saving: saving,
      ),
      final CrosswordConfig config => CrosswordView(
        config: config,
        reward: reward,
        onSolved: onSolved,
        saving: saving,
      ),
      final ClassifyConfig config => ClassifyView(
        config: config,
        reward: reward,
        onSolved: onSolved,
        saving: saving,
      ),
      final EstimateConfig config => EstimateView(
        config: config,
        reward: reward,
        onSolved: onSolved,
        saving: saving,
      ),
      final RiverCleanerConfig config => RiverCleanerView(
        activityId: state.content.activity.id,
        config: config,
        reward: reward,
        onSolved: onSolved,
        saving: saving,
      ),
      final BridgeConfig config => BridgeView(
        config: config,
        reward: reward,
        onSolved: onSolved,
        saving: saving,
      ),
      final DrainConfig config => DrainView(
        config: config,
        reward: reward,
        onSolved: onSolved,
        saving: saving,
      ),
      final RiverbankConfig config => RiverbankView(
        config: config,
        reward: reward,
        onSolved: onSolved,
        saving: saving,
      ),
      // Las trivias tienen su propia pantalla (learning) y los Retos las abren
      // por su ruta; si alguien llega aquí, se lo lleva.
      TriviaConfig() || null => const EmptyView(
        title: 'Este reto se abre desde los Retos',
        message: 'Vuelve y elígelo de la lista.',
        actionLabel: 'Ir a los Retos',
        actionLocation: AppRoutes.play,
      ),
    };
  }
}

/// Resultado del reto (patrón Resultado / Confirmación, estándar §9).
class _GameResult extends ConsumerWidget {
  const _GameResult({required this.activityId, required this.state});

  final String activityId;
  final GameActivityState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final outcome = state.outcome!;
    final content = state.content;
    final closing = content.game.closingPhrase;
    final reportNext = switch (content.activity.config) {
      ClassifyConfig(followUp: ClassifyFollowUp.report) => true,
      _ => false,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RewardHeroCard(
          rewards: outcome.rewards,
          headline: '¡Reto completado!',
          detail: content.activity.title,
          noPointsMessage: outcome.pending
              ? 'Tus Gotas XP se suman cuando vuelva el internet.'
              : outcome.rejected
              ? 'No pudimos registrar este reto, así que no sumó Gotas XP.'
              : 'Hoy este reto ya no suma: ya lo hiciste hoy o llegaste al '
                    'tope de lo que repites. Mañana vuelve a sumar, o prueba un '
                    'reto nuevo.',
        ),
        if (outcome.rejected) ...[
          const SizedBox(height: AppSpace.block),
          const InfoBox(
            title: 'No se pudo registrar',
            message:
                'No es tu culpa, y repetirlo no cambiaría nada. Prueba otro '
                'reto.',
          ),
        ],
        // ¿Esto se reporta? lleva a reportar de verdad (ADR-0028).
        if (reportNext) ...[
          const SizedBox(height: AppSpace.block),
          const InfoBox(
            tone: InfoBoxTone.safety,
            title: '¿Viste algo así en el río?',
            message:
                'Repórtalo desde un lugar seguro, sin acercarte al agua. '
                'Así llega a quien lo puede resolver.',
          ),
          const SizedBox(height: AppSpace.md),
          // Secundario: "Otro reto" sigue siendo la única acción primaria
          // (checklist §2.1).
          GdrButton.secondary(
            label: 'Hacer un reporte',
            icon: AppIcons.report,
            onPressed: () => context.go(AppRoutes.newReport),
          ),
        ],
        if (outcome.pending) ...[
          const SizedBox(height: AppSpace.block),
          const InfoBox(
            title: 'Sin internet',
            message:
                'Tu partida quedó guardada en este teléfono. Se envía sola '
                'cuando vuelva la conexión.',
          ),
        ],
        const SizedBox(height: AppSpace.block),
        PointsComparison(outcome.rewards),
        const SizedBox(height: AppSpace.block),
        AchievementsCard(outcome.rewards),
        if (closing != null) ...[
          const SizedBox(height: AppSpace.block),
          InfoBox(title: 'Para recordar', message: closing),
        ],
        const SizedBox(height: AppSpace.block),
        GdrButton(
          label: 'Otro reto',
          arrow: true,
          onPressed: () => context.go(AppRoutes.play),
        ),
        const SizedBox(height: AppSpace.md),
        GdrButton.secondary(
          label: 'Jugar otra vez',
          onPressed: () {
            if (content.activity.config case final config?) {
              restartGamePlay(ref, config);
            }
            ref
                .read(gameActivityViewModelProvider(activityId).notifier)
                .playAgain();
          },
        ),
      ],
    );
  }
}
