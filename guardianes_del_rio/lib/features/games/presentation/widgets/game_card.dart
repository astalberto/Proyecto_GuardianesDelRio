import 'package:flutter/material.dart';

import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/gdr_card.dart';
import '../../../../core/widgets/gdr_chip.dart';
import '../../domain/entities/game.dart';

/// Tarjeta de un juego en la Zona de juegos. Por ahora ninguno se puede jugar:
/// la tarjeta lo dice en texto y abre la pantalla de "próximamente".
class GameCard extends StatelessWidget {
  const GameCard({super.key, required this.game, required this.onTap});

  final Game game;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GdrCard.compact(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpace.xs,
            runSpacing: AppSpace.xs,
            children: [
              GdrChip(gameTypeLabel(game.config)),
              const GdrChip(
                'Próximamente',
                variant: GdrChipVariant.locked,
                icon: AppIcons.lock,
              ),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          Text(game.title, style: AppText.titleTile),
          const SizedBox(height: AppSpace.xxs),
          Text(game.description, style: AppText.body),
        ],
      ),
    );
  }
}

String gameTypeLabel(GameConfig config) => switch (config) {
  TriviaConfig() => 'Trivia',
  WordSearchConfig() => 'Sopa de letras',
  CrosswordConfig() => 'Crucigrama',
};

/// Pantalla del juego: la trivia tiene su propia ruta.
String gameLocation(Game game) => switch (game.config) {
  TriviaConfig(:final lessonId) => AppRoutes.trivia(lessonId),
  _ => AppRoutes.game(game.id),
};
