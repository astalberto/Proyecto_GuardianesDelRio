import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/core_providers.dart';
import '../../../../core/domain/events/progress_event.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/game.dart';
import '../viewmodels/games_hub_viewmodel.dart';
import '../widgets/game_card.dart';

/// Zona de juegos: raíz de la pestaña Jugar (patrón Listado / Hub, §9):
/// métricas, juego destacado, secciones por zona con su retícula y nota al
/// pie.
class GamesHubScreen extends ConsumerWidget {
  const GamesHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hub = ref.watch(gamesHubViewModelProvider);
    final points = ref.watch(
      progressRulesProvider.select((rules) => rules.value?.pointsByEvent),
    );
    final rewards = _Rewards(
      quiz: points?[ProgressEventType.quizCompleted],
      game: points?[ProgressEventType.gameCompleted],
    );
    return GdrScreen(
      children: [
        const ScreenHeader(
          overline: 'Aprende jugando',
          title: 'Zona de juegos',
          description:
              'Juegos sobre los ríos de Loja. Cada juego terminado te da '
              'Gotas XP, sin tiempo límite.',
        ),
        const _ProgressMetrics(),
        AsyncValueView(
          value: hub,
          onRetry: () => ref.invalidate(gamesHubViewModelProvider),
          exitLabel: 'Volver a Inicio',
          exitLocation: AppRoutes.home,
          data: (hub) => hub.isEmpty
              ? const EmptyView(
                  title: 'Pronto habrá juegos nuevos',
                  message: 'Estamos preparando más retos sobre el río.',
                  actionLabel: 'Volver a Inicio',
                  actionLocation: AppRoutes.home,
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final activity in hub.featured) ...[
                      FeaturedGameCard(
                        activity: activity,
                        rewardPoints: rewards.of(activity),
                        onPlay: () =>
                            context.go(gameActivityLocation(activity)),
                      ),
                      const SizedBox(height: AppSpace.block),
                    ],
                    for (final (index, section) in hub.sections.indexed) ...[
                      if (index > 0) const SizedBox(height: AppSpace.block),
                      _Section(section, rewards: rewards),
                    ],
                  ],
                ),
        ),
        const GdrFootnote(
          'Los juegos de cada zona vienen del periódico del Taller Urbano I '
          '(2025); los que usaban una ilustración se adaptaron para jugarlos '
          'en el teléfono. Sus textos esperan revisión docente.',
        ),
      ],
    );
  }
}

/// Gotas XP que da cada tipo de juego, según las reglas del backend (D6).
final class _Rewards {
  const _Rewards({required this.quiz, required this.game});

  final int? quiz;
  final int? game;

  int? of(GameActivity activity) =>
      activity.config is TriviaConfig ? quiz : game;
}

/// Métricas resumen (2 columnas, patrón Hub).
class _ProgressMetrics extends ConsumerWidget {
  const _ProgressMetrics();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(playerProgressProvider).value;
    if (progress == null) return const SizedBox.shrink();
    final played = progress.gamesCompleted + progress.quizzesCompleted;
    return GdrRow(
      children: [
        GdrMetric(
          value: formatThousands(played),
          label: played == 1 ? 'juego terminado' : 'juegos terminados',
        ),
        GdrMetric(
          value: formatThousands(progress.totalPoints),
          unit: 'XP',
          label: 'Gotas XP',
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.section, {required this.rewards});

  final GameSection section;
  final _Rewards rewards;

  @override
  Widget build(BuildContext context) {
    final count = section.activities.length;
    // Retícula de tarjetas compactas (estándar §9): lo jugable primero.
    final cards = [
      for (final activity in section.playable)
        PlayableGameCard(
          activity: activity,
          rewardPoints: rewards.of(activity),
          onTap: () => context.go(gameActivityLocation(activity)),
        ),
      for (final activity in section.comingSoon)
        ComingSoonGameCard(
          activity: activity,
          onTap: () => context.go(gameActivityLocation(activity)),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          section.zone.label,
          count: count == 1 ? '1 juego' : '$count juegos',
        ),
        for (var index = 0; index < cards.length; index += 2) ...[
          if (index > 0) const SizedBox(height: AppSpace.sm),
          GdrRow(
            children: [
              cards[index],
              if (index + 1 < cards.length)
                cards[index + 1]
              else
                const SizedBox.shrink(),
            ],
          ),
        ],
      ],
    );
  }
}
