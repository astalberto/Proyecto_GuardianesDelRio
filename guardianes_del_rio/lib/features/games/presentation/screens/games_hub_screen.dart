import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/core_providers.dart';
import '../../../../core/domain/events/progress_event.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/game.dart';
import '../viewmodels/games_hub_viewmodel.dart';
import '../widgets/game_card.dart';

/// Zona de juegos: raíz de la pestaña Jugar (patrón Listado / Hub, §9).
class GamesHubScreen extends ConsumerWidget {
  const GamesHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sections = ref.watch(gamesHubViewModelProvider);
    final quizReward = ref.watch(
      progressRulesProvider.select(
        (rules) => rules.value?.pointsByEvent[ProgressEventType.quizCompleted],
      ),
    );
    return GdrScreen(
      children: [
        const ScreenHeader(
          overline: 'Aprende jugando',
          title: 'Zona de juegos',
          description:
              'Trivias sobre los ríos de Loja. Cada trivia terminada te da '
              'Gotas XP, sin tiempo límite.',
        ),
        AsyncValueView(
          value: sections,
          onRetry: () => ref.invalidate(gamesHubViewModelProvider),
          exitLabel: 'Volver a Inicio',
          exitLocation: AppRoutes.home,
          data: (sections) => sections.isEmpty
              ? const EmptyView(
                  title: 'Pronto habrá juegos nuevos',
                  message: 'Estamos preparando más retos sobre el río.',
                  actionLabel: 'Volver a Inicio',
                  actionLocation: AppRoutes.home,
                )
              : Column(
                  children: [
                    for (final (index, section) in sections.indexed) ...[
                      if (index > 0) const SizedBox(height: AppSpace.block),
                      _Section(section, quizReward: quizReward),
                    ],
                  ],
                ),
        ),
        const InfoBox(
          title: 'Juegos del periódico',
          message:
              'La sopa de letras y el crucigrama del periódico del taller '
              'llegarán pronto. Mientras tanto, las trivias ya suman Gotas XP.',
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.section, {required this.quizReward});

  final GameSection section;
  final int? quizReward;

  @override
  Widget build(BuildContext context) {
    final count = section.games.length;
    return Column(
      children: [
        SectionTitle(
          section.zone?.label ?? 'Más juegos',
          count: count == 1 ? '1 juego' : '$count juegos',
        ),
        for (final (index, game) in section.games.indexed) ...[
          if (index > 0) const SizedBox(height: AppSpace.md),
          GameCard(
            game: game,
            rewardPoints: game.config is TriviaConfig ? quizReward : null,
            onTap: () => context.go(gameLocation(game)),
          ),
        ],
      ],
    );
  }
}
