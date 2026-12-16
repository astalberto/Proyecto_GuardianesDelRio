import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/core_providers.dart';
import '../../../../core/domain/events/progress_event.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/gdr_nav_list.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/game.dart';
import '../viewmodels/games_hub_viewmodel.dart';
import '../widgets/game_card.dart';

/// Retos: raíz de la pestaña Retos (patrón Listado / Hub, §9; ADR-0028):
/// las misiones arriba (ADR-0037), métricas, el reto destacado, los retos del
/// río y los juegos del periódico por zona, una lista por sección (ADR-0041),
/// y la nota al pie.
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
          overline: 'Aprende y actúa',
          title: 'Retos',
          description:
              'Retos cortos con datos reales de los ríos de Loja. Cada reto '
              'terminado te da Gotas XP.',
        ),
        const _MissionsSection(),
        const _ProgressMetrics(),
        AsyncValueView(
          value: hub,
          onRetry: () => ref.invalidate(gamesHubViewModelProvider),
          exitLabel: 'Volver a Inicio',
          exitLocation: AppRoutes.home,
          data: (hub) => hub.isEmpty
              ? const EmptyView(
                  title: 'Pronto habrá retos nuevos',
                  message: 'Estamos preparando más retos sobre el río.',
                  actionLabel: 'Volver a Inicio',
                  actionLocation: AppRoutes.home,
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (hub.highlight case final highlight?) ...[
                      FeaturedGameCard(
                        activity: highlight,
                        rewardPoints: rewards.of(highlight),
                        onPlay: () =>
                            context.go(gameActivityLocation(highlight)),
                      ),
                      const SizedBox(height: AppSpace.block),
                    ],
                    if (hub.challenges.isNotEmpty) ...[
                      _Section(
                        title: 'Retos del río',
                        activities: hub.challenges,
                        rewards: rewards,
                      ),
                      const SizedBox(height: AppSpace.block),
                    ],
                    for (final (index, section) in hub.sections.indexed) ...[
                      if (index > 0) const SizedBox(height: AppSpace.block),
                      _Section(
                        title: 'Del periódico: ${section.zone.label}',
                        activities: section.activities,
                        rewards: rewards,
                      ),
                    ],
                  ],
                ),
        ),
        const GdrFootnote(
          'Los retos del río usan datos del periódico «Alojario», del Taller '
          'de proyectos urbano arquitectónicos II, y de fuentes oficiales, y '
          'dicen de dónde sale cada uno; los juegos de cada zona son los del '
          'propio periódico. Sus textos esperan revisión docente.',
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
/// Misiones: la parte con objetivo de las Gotas XP, junto a los retos
/// (ADR-0037). Muestra cuántas siguen en curso y abre la lista.
class _MissionsSection extends ConsumerWidget {
  const _MissionsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(playerProgressProvider).value;
    final open = progress?.openMissions;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          'Misiones',
          count: switch (open) {
            null => null,
            0 => 'Todas cumplidas',
            1 => '1 en curso',
            final count => '$count en curso',
          },
        ),
        GdrNavList(
          items: [
            GdrNavItem(
              label: 'Misiones ambientales',
              icon: AppIcons.target,
              onTap: () => context.go(AppRoutes.missions),
            ),
          ],
        ),
      ],
    );
  }
}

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
          label: played == 1 ? 'reto terminado' : 'retos terminados',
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

/// Los retos de una sección en una sola tarjeta, uno por fila (E-11).
class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.activities,
    required this.rewards,
  });

  final String title;
  final List<GameActivity> activities;
  final _Rewards rewards;

  @override
  Widget build(BuildContext context) {
    final count = activities.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(title, count: count == 1 ? '1 reto' : '$count retos'),
        GdrNavList(
          items: [
            for (final activity in activities)
              gameNavItem(
                activity: activity,
                rewardPoints: rewards.of(activity),
                onTap: () => context.go(gameActivityLocation(activity)),
              ),
          ],
        ),
      ],
    );
  }
}
