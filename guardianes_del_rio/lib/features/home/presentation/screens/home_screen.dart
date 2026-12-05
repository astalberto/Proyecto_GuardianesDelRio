import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/core_providers.dart';
import '../../../../core/domain/entities/app_user.dart';
import '../../../../core/domain/entities/player_progress.dart';
import '../../../../core/domain/events/progress_event.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/content_photo_view.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_card.dart';
import '../../../../core/widgets/gdr_chip.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/flood_alert_widgets.dart';
import '../../../../core/widgets/gdr_progress_bar.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/get_home_content_usecase.dart';
import '../../home_providers.dart';

/// Inicio (patrón Dashboard, estándar §9), en el orden de ADR-0036: la
/// alerta vigente (si hay), el saludo con las Gotas XP, la misión del día,
/// el estado de los reportes, el río destacado y los accesos. Lo que ya está
/// en la barra (el mapa, Retos, Reportar) no se repite.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key, this.reportsSummary});

  /// "Mis reportes": es de la feature reports y lo pone el router, así esta
  /// feature no importa a otra (regla 4).
  final Widget? reportsSummary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(homeViewModelProvider);
    final progress = ref.watch(playerProgressProvider);
    final error = content.error ?? progress.error;
    final (loadedContent, loadedProgress) = (content.value, progress.value);

    if (loadedContent == null || loadedProgress == null) {
      return GdrScreen(
        children: [
          if (error != null)
            ErrorView(
              error: error,
              onRetry: () {
                ref.invalidate(homeViewModelProvider);
                ref.invalidate(playerProgressProvider);
              },
            )
          else
            const LoadingView(),
        ],
      );
    }

    final user = ref.watch(currentUserProvider);
    final daily = loadedProgress.dailyMission;
    return GdrScreen(
      children: [
        const ActiveFloodAlertBanner(),
        _Greeting(user: user, progress: loadedProgress),
        if (daily != null) _DailyMissionCard(daily),
        ?reportsSummary,
        _FeaturedRiverCard(loadedContent),
        const Column(
          children: [SectionTitle('Accesos rápidos'), _QuickAccessRow()],
        ),
      ],
    );
  }
}

class _FeaturedRiverCard extends StatelessWidget {
  const _FeaturedRiverCard(this.content);

  final HomeContent content;

  @override
  Widget build(BuildContext context) {
    final river = content.featuredRiver;
    final species = content.featuredSpeciesCount;
    final sectors = content.featuredSectorCount;
    final cover = river.photos.isEmpty ? null : river.photos.first;
    return GdrCard(
      onTap: () => context.go(AppRoutes.river(river.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (cover != null) ...[
            ContentPhotoView(
              photo: cover,
              aspectRatio: 16 / 9,
              borderRadius: AppRadius.brLg,
            ),
            const SizedBox(height: AppSpace.xs),
            PhotoCredit(cover),
            const SizedBox(height: AppSpace.md),
          ],
          const GdrChip('Río destacado', icon: AppIcons.waves),
          const SizedBox(height: AppSpace.md),
          Text(river.name, style: AppText.titleFeature),
          const SizedBox(height: AppSpace.xxs),
          Text.rich(
            TextSpan(
              text: '$species',
              style: AppText.display,
              children: [
                TextSpan(text: '  especies registradas', style: AppText.unit),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          GdrChip(
            sectors == 1
                ? 'Pasa por 1 sector de la ciudad'
                : 'Pasa por $sectors sectores de la ciudad',
            variant: GdrChipVariant.success,
            icon: AppIcons.pin,
          ),
          const SizedBox(height: AppSpace.md),
          Text(river.funFact, style: AppText.body),
          const SizedBox(height: AppSpace.md),
          Text(
            'Conocer este río →',
            semanticsLabel: 'Conocer este río',
            style: AppText.label.copyWith(color: AppColors.teal),
          ),
        ],
      ),
    );
  }
}

/// Saludo compacto con el nivel y las Gotas XP. La tarjeta completa del
/// jugador vive en Perfil.
class _Greeting extends StatelessWidget {
  const _Greeting({required this.user, required this.progress});

  final AppUser user;
  final PlayerProgress progress;

  @override
  Widget build(BuildContext context) {
    final level = progress.level;
    return Row(
      children: [
        const GdrIconBadge(
          icon: AppIcons.sprout,
          size: 48,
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
                child: Text('¡Hola, ${user.alias}!', style: AppText.titleCard),
              ),
              Text(
                'Nivel ${level.number} · ${level.name}',
                style: AppText.helper,
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpace.xs),
        GdrChip(
          '${formatThousands(progress.totalPoints)} Gotas XP',
          variant: GdrChipVariant.reward,
          icon: AppIcons.drop,
        ),
      ],
    );
  }
}

/// La misión del día: lo que cuenta, cuánto falta y el acceso a todas las
/// misiones, que viven en Retos.
class _DailyMissionCard extends StatelessWidget {
  const _DailyMissionCard(this.mission);

  final MissionStatus mission;

  @override
  Widget build(BuildContext context) {
    final remaining = mission.endsAt.difference(DateTime.now());
    final label = _progressLabel(mission);
    return GdrCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: GdrChip(
                    'Misión del día · ${formatReward(mission.rewardPoints)}',
                    variant: GdrChipVariant.reward,
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.xs),
              const Icon(AppIcons.clock, size: 14, color: AppColors.textMuted),
              const SizedBox(width: AppSpace.xxs),
              Text(
                formatRemaining(remaining),
                semanticsLabel: 'Termina en ${formatRemaining(remaining)}',
                style: AppText.helper,
              ),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          Text(mission.title, style: AppText.titleCard),
          const SizedBox(height: AppSpace.sm),
          if (mission.completed)
            const GdrChip(
              '¡Misión cumplida! Vuelve mañana',
              variant: GdrChipVariant.success,
              icon: AppIcons.checkCircle,
            )
          else ...[
            Text(label, style: AppText.label.copyWith(color: AppColors.teal)),
            const SizedBox(height: 6),
            GdrProgressBar(
              value: mission.current / mission.target,
              semanticLabel: label,
            ),
          ],
          const SizedBox(height: AppSpace.md),
          GdrButton.secondary(
            label: 'Ver misiones',
            onPressed: () => context.go(AppRoutes.missions),
          ),
        ],
      ),
    );
  }

  static String _progressLabel(MissionStatus mission) {
    final noun = mission.eventType == ProgressEventType.questionAnswered
        ? 'preguntas'
        : 'completadas';
    return '${mission.current} / ${mission.target} $noun';
  }
}

class _QuickAccessRow extends StatelessWidget {
  const _QuickAccessRow();

  @override
  Widget build(BuildContext context) {
    return GdrRow(
      children: [
        _QuickAccess(
          icon: AppIcons.book,
          label: 'Lecciones',
          onTap: () => context.go(AppRoutes.explore),
        ),
        _QuickAccess(
          icon: AppIcons.data,
          label: 'Eco-Datos',
          highlighted: true,
          onTap: () => context.go(AppRoutes.waterQuality),
        ),
      ],
    );
  }
}

class _QuickAccess extends StatelessWidget {
  const _QuickAccess({
    required this.icon,
    required this.label,
    required this.onTap,
    this.highlighted = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return GdrCard.compact(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.xxs,
        vertical: AppSpace.lg,
      ),
      child: Column(
        children: [
          GdrIconBadge(
            icon: icon,
            size: 42,
            background: highlighted ? AppColors.lime : AppColors.tint,
          ),
          const SizedBox(height: AppSpace.xs),
          Text(label, textAlign: TextAlign.center, style: AppText.label),
        ],
      ),
    );
  }
}
