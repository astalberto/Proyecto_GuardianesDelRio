import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/navigation/app_routes.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../../core/widgets/state_views.dart';
import '../viewmodels/games_hub_viewmodel.dart';
import '../widgets/game_card.dart';

/// Zona de juegos: raíz de la pestaña Jugar.
class GamesHubScreen extends ConsumerWidget {
  const GamesHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sections = ref.watch(gamesHubViewModelProvider);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            const ScreenHeader(
              overline: 'Aprende jugando',
              title: 'Zona de juegos',
              description:
                  'Trivias y juegos sobre los ríos de Loja. Cada partida te da '
                  'Gotas XP.',
            ),
            const SizedBox(height: 20),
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
                        for (final section in sections) _Section(section),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.section);

  final GameSection section;

  @override
  Widget build(BuildContext context) {
    final count = section.games.length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        children: [
          SectionTitle(
            section.zone?.label ?? 'Más juegos',
            count: count == 1 ? '1 juego' : '$count juegos',
          ),
          for (final game in section.games)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: GameCard(
                game: game,
                onTap: () => context.go(gameLocation(game)),
              ),
            ),
        ],
      ),
    );
  }
}
