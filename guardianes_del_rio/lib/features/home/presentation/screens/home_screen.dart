import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/core_providers.dart';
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
import '../../../../core/widgets/gdr_progress_bar.dart';
import '../../../../core/widgets/map/river_map.dart';
import '../../../../core/widgets/map/schematic_river_map.dart';
import '../../../../core/widgets/player_hero_card.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/get_home_content_usecase.dart';
import '../../home_providers.dart';

/// Inicio (patrón Dashboard, estándar §9).
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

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
        PlayerHeroCard(
          user: user,
          progress: loadedProgress,
          title: '¡Hola, ${user.alias}!',
          subtitle: 'Sigue explorando los ríos de Loja',
          onTap: () => context.go(AppRoutes.levels),
        ),
        _FeaturedRiverCard(loadedContent),
        Column(
          children: [
            const SectionTitle('Mapa de Loja', count: 'Toca un hito'),
            _MapPreviewCard(loadedContent),
          ],
        ),
        if (daily != null) _DailyChallengeCard(daily),
        const Column(
          children: [SectionTitle('Accesos rápidos'), _QuickAccessRow()],
        ),
        GdrButton(
          label: 'Generar reporte',
          icon: AppIcons.report,
          onPressed: () => context.go(AppRoutes.newReport),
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

class _MapPreviewCard extends StatelessWidget {
  const _MapPreviewCard(this.content);

  final HomeContent content;

  @override
  Widget build(BuildContext context) {
    return GdrCard(
      padding: const EdgeInsets.all(AppSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: AppRadius.brLg,
            child: SizedBox(
              height: 220,
              child: SchematicRiverMap(
                bounds: GeoBounds.cityCore,
                cover: true,
                interactive: false,
                labeledSpotIds: const {'A3', 'B1', 'B2', 'C1'},
                props: RiverMapProps(
                  scene: RiverMapScene.from(content.rivers, content.sectors),
                  onSpotTap: (id) => context.go(AppRoutes.mapAtSector(id)),
                  onRiverTap: (id) => context.go(AppRoutes.river(id)),
                  onBackgroundTap: () => context.go(AppRoutes.map),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpace.md),
          Wrap(
            spacing: AppSpace.lg,
            runSpacing: AppSpace.xxs,
            children: [
              for (final river in content.rivers)
                RiverLegendItem(id: river.id, name: river.name),
            ],
          ),
        ],
      ),
    );
  }
}

/// Muestra de color y nombre de un río (toda visualización lleva leyenda,
/// estándar §7.3).
class RiverLegendItem extends StatelessWidget {
  const RiverLegendItem({super.key, required this.id, required this.name});

  final String id;
  final String name;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 18,
          height: 5,
          decoration: BoxDecoration(
            color: riverColor(id),
            borderRadius: AppRadius.brPill,
          ),
        ),
        const SizedBox(width: 6),
        Text(name, style: AppText.helper),
      ],
    );
  }
}

class _DailyChallengeCard extends StatelessWidget {
  const _DailyChallengeCard(this.mission);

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
                    'Reto diario · ${formatReward(mission.rewardPoints)}',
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
              '¡Reto cumplido! Vuelve mañana',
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
          if (!mission.completed) ...[
            GdrButton(
              label: 'Ir a los retos',
              arrow: true,
              onPressed: () => context.go(AppRoutes.play),
            ),
            const SizedBox(height: AppSpace.md),
          ],
          GdrButton.secondary(
            label: 'Ver todas las misiones',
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
          label: 'Historia viva',
          onTap: () => context.go(AppRoutes.explore),
        ),
        _QuickAccess(
          icon: AppIcons.data,
          label: 'Eco-Datos',
          highlighted: true,
          onTap: () => context.go(AppRoutes.waterQuality),
        ),
        _QuickAccess(
          icon: AppIcons.play,
          label: 'Retos',
          onTap: () => context.go(AppRoutes.play),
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
