import 'package:flutter/material.dart';

import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/gdr_card.dart';
import '../../../../core/widgets/gdr_chip.dart';
import '../../domain/entities/game.dart';

/// Tarjeta de un juego en la Zona de juegos. Las trivias se juegan; los
/// minijuegos del periódico (fase 2 en RF-06) dicen en texto que llegan
/// pronto y abren su pantalla de "próximamente".
class GameCard extends StatelessWidget {
  const GameCard({
    super.key,
    required this.game,
    required this.onTap,
    this.rewardPoints,
  });

  final Game game;
  final VoidCallback onTap;

  /// Gotas XP que da terminarlo, según las reglas del backend (D6).
  final int? rewardPoints;

  @override
  Widget build(BuildContext context) {
    final playable = isPlayable(game);
    final reward = rewardPoints;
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
              if (!playable)
                const GdrChip(
                  'Próximamente',
                  variant: GdrChipVariant.locked,
                  icon: AppIcons.lock,
                )
              else if (reward != null && reward > 0)
                GdrChip(formatReward(reward), variant: GdrChipVariant.reward),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          Text(game.title, style: AppText.titleTile),
          const SizedBox(height: AppSpace.xxs),
          Text(game.description, style: AppText.body),
          if (playable) ...[
            const SizedBox(height: AppSpace.sm),
            Text(
              'Jugar →',
              semanticsLabel: 'Jugar',
              style: AppText.label.copyWith(color: AppColors.teal),
            ),
          ],
        ],
      ),
    );
  }
}

/// Por ahora solo las trivias se pueden jugar.
bool isPlayable(Game game) => game.config is TriviaConfig;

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
