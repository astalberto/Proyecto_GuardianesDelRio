import 'package:flutter/material.dart';

import '../domain/entities/app_user.dart';
import '../domain/entities/player_progress.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../utils/formatters.dart';
import 'gdr_card.dart';
import 'gdr_chip.dart';
import 'gdr_common.dart';
import 'gdr_progress_bar.dart';

/// Tarjeta héroe con la identidad y el avance del jugador. Los números los
/// entrega el backend; aquí solo se muestran. Con [onTap], toda la tarjeta
/// lleva a los niveles (ADR-0036).
class PlayerHeroCard extends StatelessWidget {
  const PlayerHeroCard({
    super.key,
    required this.user,
    required this.progress,
    required this.title,
    required String this.subtitle,
    this.onTap,
  }) : compact = false;

  /// El saludo de Inicio (E-12): el nombre, el nivel, la racha y cuánto falta
  /// para el siguiente nivel. Sin el ícono, sin subtítulo y sin el total de
  /// Gotas XP, que ya está en la cabecera; el total va en Perfil.
  const PlayerHeroCard.compact({
    super.key,
    required this.user,
    required this.progress,
    required this.title,
    this.onTap,
  }) : subtitle = null,
       compact = true;

  final AppUser user;
  final PlayerProgress progress;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) =>
      compact ? _compact(context) : _full(context);

  Widget _compact(BuildContext context) => GdrCard.hero(
    onTap: onTap,
    padding: const EdgeInsets.all(AppSpace.lg),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  style: AppText.titleFeature.copyWith(
                    color: AppColors.onDark,
                    height: 1.2,
                  ),
                ),
              ),
            ),
            if (onTap != null)
              const Icon(
                AppIcons.chevronRight,
                color: AppColors.lime,
                semanticLabel: 'Ver niveles',
              ),
          ],
        ),
        const SizedBox(height: AppSpace.sm),
        _Chips(progress),
        const SizedBox(height: AppSpace.md),
        GdrProgressBar(
          value: progress.levelProgress,
          onDark: true,
          semanticLabel: 'Avance hacia el siguiente nivel',
        ),
        const SizedBox(height: AppSpace.xs),
        Text(
          nextLevelLine(progress),
          style: AppText.body.copyWith(color: AppColors.onDarkMuted),
        ),
      ],
    ),
  );

  Widget _full(BuildContext context) {
    final level = progress.level;
    final next = level.nextMinPoints;
    final points = progress.totalPoints;
    final amount = next == null
        ? formatThousands(points)
        : '${formatThousands(points)} / ${formatThousands(next)}';
    return GdrCard.hero(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const GdrIconBadge(
                icon: AppIcons.sprout,
                size: 56,
                background: AppColors.lime,
                foreground: AppColors.navy,
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: AppText.titleFeature.copyWith(
                          color: AppColors.onDark,
                          height: 1.2,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle ?? '',
                      style: AppText.body.copyWith(
                        color: AppColors.onDarkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          _Chips(progress),
          const SizedBox(height: AppSpace.md),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Gotas XP',
                  style: AppText.label.copyWith(color: AppColors.onDark),
                ),
              ),
              Text(
                amount,
                style: AppText.label.copyWith(
                  color: AppColors.onDarkMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          GdrProgressBar(
            value: progress.levelProgress,
            onDark: true,
            semanticLabel: 'Avance hacia el siguiente nivel',
          ),
          const SizedBox(height: AppSpace.xs),
          Text(
            nextLevelLine(progress),
            style: AppText.body.copyWith(color: AppColors.onDarkMuted),
          ),
          if (onTap != null) ...[
            const SizedBox(height: AppSpace.md),
            Text(
              'Ver niveles →',
              semanticsLabel: 'Ver niveles',
              style: AppText.label.copyWith(color: AppColors.lime),
            ),
          ],
        ],
      ),
    );
  }
}

/// El nivel y la racha.
class _Chips extends StatelessWidget {
  const _Chips(this.progress);

  final PlayerProgress progress;

  @override
  Widget build(BuildContext context) {
    final level = progress.level;
    final streak = progress.streakDays;
    return Wrap(
      spacing: AppSpace.xs,
      runSpacing: AppSpace.xs,
      children: [
        GdrChip(
          'Nivel ${level.number} · ${level.name}',
          variant: GdrChipVariant.reward,
        ),
        GdrChip(
          streak == 1 ? '1 día' : '$streak días',
          variant: GdrChipVariant.onDark,
          icon: AppIcons.streak,
          semanticLabel: streak == 1
              ? 'Racha de 1 día'
              : 'Racha de $streak días',
        ),
      ],
    );
  }
}

/// "Te faltan 65 Gotas XP para el Nivel 2 · Vertiente", o el aviso del nivel
/// más alto. Sin la escalera (un resumen anterior a ADR-0036) omite el nombre.
String nextLevelLine(PlayerProgress progress) {
  final missing = progress.pointsToNextLevel;
  if (missing == null) return 'Llegaste al nivel más alto.';
  final next = progress.nextLevel;
  // Con espacio de no separación: "Nivel" y su número no se parten.
  final target = next == null
      ? 'el Nivel\u00A0${progress.level.number + 1}'
      : 'el Nivel\u00A0${next.number} · ${next.name}';
  return missing == 1
      ? 'Te falta 1 Gota XP para $target.'
      : 'Te faltan ${formatThousands(missing)} Gotas XP para $target.';
}
