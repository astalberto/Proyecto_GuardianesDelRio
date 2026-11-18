import 'package:flutter/material.dart';

import '../../../../core/navigation/app_routes.dart';
import '../../domain/entities/game.dart';

/// Tarjeta de un juego en la Zona de juegos.
///
/// PROVISIONAL: `Card` y `Chip` de Material hasta que existan la tarjeta
/// compacta y los chips del sistema de diseño (F0.2).
class GameCard extends StatelessWidget {
  const GameCard({super.key, required this.game, required this.onTap});

  final Game game;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Card.outlined(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Chip(
                    label: Text(gameTypeLabel(game.config)),
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    game.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    game.description,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Jugar →',
                    semanticsLabel: 'Jugar',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.secondary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String gameTypeLabel(GameConfig config) => switch (config) {
  TriviaConfig() => 'Trivia',
  WordSearchConfig() => 'Sopa de letras',
  CrosswordConfig() => 'Crucigrama',
};

/// Pantalla donde se juega: la trivia tiene su propia ruta.
String gameLocation(Game game) => switch (game.config) {
  TriviaConfig(:final lessonId) => AppRoutes.trivia(lessonId),
  _ => AppRoutes.game(game.id),
};
