import 'package:flutter/material.dart';

import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_card.dart';
import '../../../../core/widgets/gdr_chip.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../domain/entities/game.dart';
import 'game_widgets.dart';

/// Tarjeta compacta de un reto (Hub, estándar §9): tipo, título, dificultad y
/// recompensa.
///
/// En la retícula de 2 columnas va en vertical y necesita un alto acotado
/// (`GdrRow` iguala la fila): el pie con los chips y "Jugar →" se ancla
/// abajo para que las tarjetas de una fila terminen alineadas. Con
/// [horizontal], para una sola columna, el ícono va a la izquierda y "Jugar →"
/// a la derecha de los chips: el mismo contenido en la mitad del alto.
class PlayableGameCard extends StatelessWidget {
  const PlayableGameCard({
    super.key,
    required this.activity,
    required this.onTap,
    this.rewardPoints,
    this.horizontal = false,
  });

  final GameActivity activity;
  final VoidCallback onTap;

  /// Gotas XP que da terminarla, según las reglas del backend (D6).
  final int? rewardPoints;

  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    final description = activity.description;
    final icon = GdrIconBadge(icon: activityTypeIcon(activity.type), size: 40);
    final text = <Widget>[
      Text(activity.title, style: AppText.titleTile),
      // El tipo solo si agrega algo: "Sopa de letras" no se repite.
      if (!activity.title.toLowerCase().contains(
        activity.type.label.toLowerCase(),
      ))
        Text(
          activity.type.label,
          style: AppText.helper.copyWith(color: AppColors.textMuted),
        ),
      if (description != null) ...[
        const SizedBox(height: AppSpace.xxs),
        Text(description, style: AppText.body),
      ],
    ];
    const play = _PlayLabel();
    if (horizontal) {
      return GdrCard.compact(
        onTap: onTap,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            icon,
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ...text,
                  const SizedBox(height: AppSpace.sm),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(child: _chips()),
                      const SizedBox(width: AppSpace.xs),
                      play,
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }
    return GdrCard.compact(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          icon,
          const SizedBox(height: AppSpace.sm),
          ...text,
          const SizedBox(height: AppSpace.sm),
          const Spacer(),
          _chips(),
          const SizedBox(height: AppSpace.sm),
          play,
        ],
      ),
    );
  }

  Widget _chips() {
    final reward = rewardPoints;
    final difficulty = activity.difficulty;
    return Wrap(
      spacing: AppSpace.xs,
      runSpacing: AppSpace.xs,
      children: [
        if (difficulty != null)
          GdrChip(
            difficulty.label,
            variant: difficulty == GameDifficulty.easy
                ? GdrChipVariant.success
                : GdrChipVariant.warning,
            semanticLabel: 'Dificultad ${difficulty.label.toLowerCase()}',
          ),
        if (reward != null && reward > 0)
          GdrChip(formatReward(reward), variant: GdrChipVariant.reward),
      ],
    );
  }
}

/// "Jugar →": la acción de la tarjeta dicha en texto (§11).
class _PlayLabel extends StatelessWidget {
  const _PlayLabel();

  @override
  Widget build(BuildContext context) {
    return Text(
      'Jugar →',
      semanticsLabel: 'Jugar',
      style: AppText.label.copyWith(color: AppColors.teal),
    );
  }
}

/// Tarjeta héroe del reto destacado (patrón Hub, estándar §9).
class FeaturedGameCard extends StatelessWidget {
  const FeaturedGameCard({
    super.key,
    required this.activity,
    required this.onPlay,
    this.rewardPoints,
  });

  final GameActivity activity;
  final VoidCallback onPlay;
  final int? rewardPoints;

  @override
  Widget build(BuildContext context) {
    final reward = rewardPoints;
    final description = activity.description;
    return GdrCard.hero(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GdrIconBadge(
                icon: activityTypeIcon(activity.type),
                size: 48,
                background: AppColors.lime,
                foreground: AppColors.navyDeep,
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Text(
                  'RETO DESTACADO',
                  style: AppText.overline.copyWith(color: AppColors.lime),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          Semantics(
            header: true,
            child: Text(
              activity.title,
              style: AppText.titleFeature.copyWith(color: AppColors.onDark),
            ),
          ),
          if (description != null) ...[
            const SizedBox(height: AppSpace.xxs),
            Text(
              description,
              style: AppText.bodyLead.copyWith(color: AppColors.onDarkMuted),
            ),
          ],
          const SizedBox(height: AppSpace.md),
          Wrap(
            spacing: AppSpace.xs,
            runSpacing: AppSpace.xs,
            children: [
              GdrChip(activity.type.label, variant: GdrChipVariant.onDark),
              if (reward != null && reward > 0)
                GdrChip(formatReward(reward), variant: GdrChipVariant.reward),
            ],
          ),
          const SizedBox(height: AppSpace.block),
          GdrButton(label: 'Jugar', arrow: true, onPressed: onPlay),
        ],
      ),
    );
  }
}

/// Pantalla de la actividad: la trivia tiene su propia ruta.
String gameActivityLocation(GameActivity activity) => switch (activity.config) {
  TriviaConfig(:final lessonId) => AppRoutes.trivia(lessonId),
  _ => AppRoutes.game(activity.id),
};
