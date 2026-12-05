import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/core_providers.dart';
import '../../../../core/data/progress/progress_rules.dart';
import '../../../../core/domain/entities/player_progress.dart';
import '../../../../core/domain/events/progress_event.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_card.dart';
import '../../../../core/widgets/gdr_chip.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/gdr_progress_bar.dart';
import '../../../../core/widgets/player_hero_card.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../../core/widgets/state_views.dart';

/// Los niveles del río (ADR-0036): el nivel actual, la escalera completa con
/// lo que significa cada nivel y cómo se ganan Gotas XP. Los niveles
/// reconocen el avance y no bloquean nada. El nivel lo calcula el backend; la
/// tabla de cómo ganar sale de la configuración (D6), no del código.
class LevelsScreen extends ConsumerWidget {
  const LevelsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(playerProgressProvider);
    final rules = ref.watch(progressRulesProvider).value;
    return GdrScreen(
      children: [
        const ScreenHeader(
          backLabel: 'Perfil y progreso',
          backLocation: AppRoutes.profile,
          overline: 'Tu camino',
          title: 'Niveles del río',
          description:
              'Cada Gota XP te acerca al siguiente nivel. Los niveles '
              'reconocen lo que aprendes: no bloquean nada.',
        ),
        AsyncValueView(
          value: progress,
          onRetry: () => ref.invalidate(playerProgressProvider),
          exitLabel: 'Volver a Perfil',
          exitLocation: AppRoutes.profile,
          data: (progress) => _LevelsBody(progress, rules: rules),
        ),
      ],
    );
  }
}

class _LevelsBody extends StatelessWidget {
  const _LevelsBody(this.progress, {required this.rules});

  final PlayerProgress progress;
  final ProgressRules? rules;

  /// La escalera del backend; un resumen anterior a ADR-0036 no la trae y se
  /// usa la de la configuración.
  List<LevelTier> get _tiers => progress.levels.isNotEmpty
      ? progress.levels
      : [
          for (final level in rules?.levels ?? const <LevelRule>[])
            LevelTier(
              number: level.level,
              name: level.name,
              minPoints: level.minPoints,
              description: level.description,
            ),
        ];

  @override
  Widget build(BuildContext context) {
    final tiers = _tiers;
    final repeats = progress.repeats;
    final rules = this.rules;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CurrentLevelCard(progress),
        if (repeats != null && repeats.dailyCap != null) ...[
          const SizedBox(height: AppSpace.block),
          _RepeatsBox(repeats),
        ],
        if (tiers.isNotEmpty) ...[
          const SizedBox(height: AppSpace.block),
          SectionTitle(
            'Los niveles',
            count: 'Vas en el ${progress.level.number} de ${tiers.length}',
          ),
          for (final (index, tier) in tiers.indexed) ...[
            if (index > 0) const SizedBox(height: AppSpace.xs),
            _TierCard(tier, state: progress.stateOf(tier)),
          ],
        ],
        if (rules != null) ...[
          const SizedBox(height: AppSpace.block),
          const SectionTitle('Cómo ganar Gotas XP'),
          _HowToEarnCard(rules),
        ],
        const SizedBox(height: AppSpace.block),
        GdrButton(
          label: 'Ir a los retos',
          arrow: true,
          onPressed: () => context.go(AppRoutes.play),
        ),
        const SizedBox(height: AppSpace.sm),
        GdrButton.secondary(
          label: 'Ver insignias',
          onPressed: () => context.go(AppRoutes.badges),
        ),
      ],
    );
  }
}

class _CurrentLevelCard extends StatelessWidget {
  const _CurrentLevelCard(this.progress);

  final PlayerProgress progress;

  @override
  Widget build(BuildContext context) {
    final level = progress.level;
    final next = level.nextMinPoints;
    final points = progress.totalPoints;
    return GdrCard.hero(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const GdrIconBadge(
                icon: AppIcons.waves,
                size: 56,
                background: AppColors.lime,
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TU NIVEL',
                      style: AppText.overline.copyWith(
                        color: AppColors.onDarkMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Semantics(
                      header: true,
                      child: Text(
                        'Nivel ${level.number} · ${level.name}',
                        style: AppText.titleFeature.copyWith(
                          color: AppColors.onDark,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (level.description.isNotEmpty) ...[
            const SizedBox(height: AppSpace.md),
            Text(
              level.description,
              style: AppText.bodyLead.copyWith(color: AppColors.onDark),
            ),
          ],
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
                next == null
                    ? formatThousands(points)
                    : '${formatThousands(points)} / ${formatThousands(next)}',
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
        ],
      ),
    );
  }
}

/// El tope diario de lo repetible (D9), dicho en positivo: lo nuevo suma
/// siempre.
class _RepeatsBox extends StatelessWidget {
  const _RepeatsBox(this.repeats);

  final RepeatAllowance repeats;

  @override
  Widget build(BuildContext context) {
    final cap = formatThousands(repeats.dailyCap!);
    final what = _joinNouns([
      for (final type in repeats.eventTypes) ?_repeatNoun(type),
    ]);
    final today = repeats.reached
        ? 'Hoy ya llegaste al tope: mañana vuelve a sumar.'
        : 'Hoy llevas ${formatThousands(repeats.earnedToday)} de $cap.';
    return InfoBox(
      title: 'Lo nuevo siempre suma',
      message:
          'La primera vez que haces algo siempre suma. Repetir $what suma '
          'hasta $cap Gotas XP por día. $today',
    );
  }

  static String? _repeatNoun(ProgressEventType type) => switch (type) {
    ProgressEventType.questionAnswered => 'preguntas',
    ProgressEventType.quizCompleted => 'trivias',
    ProgressEventType.gameCompleted => 'retos',
    _ => null,
  };

  static String _joinNouns(List<String> nouns) => switch (nouns) {
    [] => 'actividades',
    [final only] => only,
    [...final rest, final last] => '${rest.join(', ')} y $last',
  };
}

class _TierCard extends StatelessWidget {
  const _TierCard(this.tier, {required this.state});

  final LevelTier tier;
  final LevelTierState state;

  @override
  Widget build(BuildContext context) {
    final current = state == LevelTierState.current;
    final reached = state != LevelTierState.upcoming;
    final chip = switch (state) {
      LevelTierState.reached => const GdrChip(
        'Logrado',
        variant: GdrChipVariant.success,
        icon: AppIcons.checkCircle,
      ),
      LevelTierState.current => const GdrChip(
        'Tu nivel',
        variant: GdrChipVariant.reward,
      ),
      LevelTierState.upcoming => const GdrChip('Por lograr'),
    };
    return MergeSemantics(
      child: GdrCard(
        variant: current ? GdrCardVariant.highlighted : GdrCardVariant.compact,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _TierNumber(tier.number, reached: reached),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tier.name,
                        semanticsLabel: 'Nivel ${tier.number}, ${tier.name}',
                        style: AppText.titleCard,
                      ),
                      Text(
                        tier.minPoints == 0
                            ? 'Desde el inicio'
                            : 'Desde ${formatThousands(tier.minPoints)} '
                                  'Gotas XP',
                        style: AppText.label.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.xs),
            chip,
            if (tier.description.isNotEmpty) ...[
              const SizedBox(height: AppSpace.xs),
              Text(tier.description, style: AppText.body),
            ],
          ],
        ),
      ),
    );
  }
}

/// Número del nivel en un círculo: lima si ya se alcanzó (estándar §11).
class _TierNumber extends StatelessWidget {
  const _TierNumber(this.number, {required this.reached});

  final int number;
  final bool reached;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: reached ? AppColors.lime : AppColors.tint,
          shape: BoxShape.circle,
        ),
        child: Text(
          '$number',
          style: AppText.titleCard.copyWith(color: AppColors.navyDeep),
        ),
      ),
    );
  }
}

/// Cuánto da cada actividad, leído de la configuración (D6).
class _HowToEarnCard extends StatelessWidget {
  const _HowToEarnCard(this.rules);

  final ProgressRules rules;

  static const _activities = [
    (
      ProgressEventType.lessonCompleted,
      'Terminar una lección',
      'La primera vez',
    ),
    (
      ProgressEventType.quizCompleted,
      'Completar una trivia',
      'Cada trivia, una vez al día',
    ),
    (
      ProgressEventType.gameCompleted,
      'Completar un reto',
      'Cada reto, una vez al día',
    ),
    (
      ProgressEventType.questionAnswered,
      'Responder una pregunta',
      'Cada pregunta, una vez al día',
    ),
    (
      ProgressEventType.contentViewed,
      'Leer una ficha destacada',
      'La primera vez',
    ),
    (ProgressEventType.dailyLogin, 'Entrar a la app', 'Una vez al día'),
  ];

  @override
  Widget build(BuildContext context) {
    final rows = [
      for (final (type, label, cadence) in _activities)
        if ((rules.pointsByEvent[type] ?? 0) > 0)
          (label, cadence, formatReward(rules.pointsByEvent[type]!)),
      if (_missionRange(rules) case final range?)
        ('Cumplir una misión', 'Lo dice cada misión', range),
    ];
    return GdrCard.compact(
      child: Column(
        children: [
          for (final (index, (label, cadence, reward)) in rows.indexed) ...[
            if (index > 0) const Divider(height: AppSpace.xxl),
            // La recompensa va debajo y no al lado: con el texto grande, "+75
            // a +100 Gotas XP" no cabe junto al nombre a 360 de ancho.
            MergeSemantics(
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: AppText.titleTile),
                    const SizedBox(height: 2),
                    Text(
                      cadence,
                      style: AppText.helper.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: AppSpace.xs),
                    GdrChip(reward, variant: GdrChipVariant.reward),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// "+50 a +100 Gotas XP", o un solo valor si todas dan lo mismo.
  static String? _missionRange(ProgressRules rules) {
    final rewards = [for (final mission in rules.missions) mission.rewardPoints]
      ..sort();
    if (rewards.isEmpty) return null;
    final (low, high) = (rewards.first, rewards.last);
    return low == high
        ? formatReward(low)
        : '+${formatThousands(low)} a +${formatThousands(high)} Gotas XP';
  }
}
