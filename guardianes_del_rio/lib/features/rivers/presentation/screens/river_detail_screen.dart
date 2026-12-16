import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/domain/entities/sector.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_card.dart';
import '../../../../core/widgets/gdr_chip.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/map/river_map.dart';
import '../../../../core/widgets/map/schematic_river_map.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../../core/widgets/sector_widgets.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/river_details.dart';
import '../../rivers_providers.dart';
import '../widgets/river_photo_gallery.dart';

/// Ficha del río (patrón Detalle de datos, estándar §9).
class RiverDetailScreen extends ConsumerWidget {
  const RiverDetailScreen({super.key, required this.riverId});

  final String riverId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(riverDetailViewModelProvider(riverId));
    return GdrScreen(
      children: [
        ScreenHeader(
          backLabel: 'Mapa de los ríos',
          backLocation: AppRoutes.map,
          overline: 'Ficha del río',
          title: detail.value?.river.name ?? 'Río',
        ),
        AsyncValueView(
          value: detail,
          onRetry: () => ref.invalidate(riverDetailViewModelProvider(riverId)),
          exitLabel: 'Volver al mapa',
          exitLocation: AppRoutes.map,
          data: (detail) => _RiverBody(detail),
        ),
      ],
    );
  }
}

class _RiverBody extends StatelessWidget {
  const _RiverBody(this.detail);

  final RiverDetail detail;

  @override
  Widget build(BuildContext context) {
    final river = detail.river;
    final zones = detail.zones.map((zone) => zone.label).join(' · ');
    final lessonId = river.lessonId;
    final gap = const SizedBox(height: AppSpace.block);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (river.photos.isNotEmpty) ...[
          RiverPhotoGallery(photos: river.photos),
          gap,
        ],
        GdrCard.hero(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GdrChip(zones, variant: GdrChipVariant.onDark),
              const SizedBox(height: AppSpace.md),
              Text(
                river.summary,
                style: AppText.reading.copyWith(color: AppColors.onDark),
              ),
              const SizedBox(height: AppSpace.lg),
              InfoBox(
                tone: InfoBoxTone.onDark,
                title: '¿Sabías que…?',
                message: river.funFact,
              ),
            ],
          ),
        ),
        gap,
        GdrRow(
          children: [
            GdrMetric(
              value: '${detail.sectors.length}',
              label: 'sectores del recorrido',
            ),
            GdrMetric(
              value: '${detail.speciesCount}',
              label: 'especies registradas',
            ),
            GdrMetric(
              value: '${detail.testimonyCount}',
              label: 'voces de vecinos',
            ),
          ],
        ),
        gap,
        GdrCard(
          padding: const EdgeInsets.all(AppSpace.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: AppRadius.brLg,
                child: SizedBox(
                  height: 230,
                  child: SchematicRiverMap(
                    interactive: false,
                    labeledSpotIds: const {},
                    props: RiverMapProps(
                      scene: RiverMapScene.from(
                        detail.allRivers,
                        detail.sectors,
                      ),
                      selectedRiverId: river.id,
                      onSpotTap: (id) => context.go(AppRoutes.sector(id)),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpace.sm),
              const GdrFootnote(
                'Vista esquemática con el trazado del río. Toca un punto para '
                'abrir su sector.',
              ),
            ],
          ),
        ),
        gap,
        SectionTitle('Lo que documenta el periódico', bottom: true),
        _TopicsCard({
          for (final topic in SectorTopic.values)
            if ((detail.sectorsByTopic[topic] ?? 0) > 0)
              topic: detail.sectorsByTopic[topic]!,
        }),
        const SizedBox(height: AppSpace.md),
        InfoBox(
          tone: InfoBoxTone.safety,
          title: 'Cuídate y cuídalo',
          message:
              '${river.careTip} Mira el río siempre desde un lugar seguro, '
              'sin acercarte a la orilla.',
        ),
        gap,
        SectionTitle(
          'Sectores del recorrido',
          count: '${detail.sectors.length}',
        ),
        for (final sector in detail.sectors)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.sm),
            child: SectorTile(
              sector: sector,
              onTap: () => context.go(AppRoutes.sector(sector.id)),
            ),
          ),
        const SizedBox(height: AppSpace.xs),
        MoreInfo(
          child: Text(
            river.moreInfo,
            style: AppText.body.copyWith(color: AppColors.textBody),
          ),
        ),
        const SizedBox(height: AppSpace.md),
        if (lessonId != null) ...[
          GdrButton(
            label: 'Aprender sobre este río',
            icon: AppIcons.book,
            arrow: true,
            onPressed: () => context.go(AppRoutes.lesson(lessonId)),
          ),
          const SizedBox(height: AppSpace.md),
        ],
        // El estado del río (alertas y datos) vive en Eco-Datos (ADR-0037).
        GdrButton.secondary(
          label: 'Estado de este río',
          icon: AppIcons.data,
          onPressed: () => context.go(AppRoutes.waterQualityFor(river.id)),
        ),
        const SizedBox(height: AppSpace.md),
        GdrButton.secondary(
          label: 'Crear un reporte',
          icon: AppIcons.report,
          onPressed: () => context.go(AppRoutes.newReport),
        ),
        const SizedBox(height: AppSpace.lg),
        const EditorialSourceNote(),
        if (river.photos.isNotEmpty) ...[
          const SizedBox(height: AppSpace.xs),
          const GdrFootnote(
            'Las fotos tienen licencia libre. Toca una para ver su autor, su '
            'licencia y su fuente.',
          ),
        ],
      ],
    );
  }
}

/// Los temas que documenta el periódico, en una sola tarjeta con la línea de
/// borde entre fila y fila (§6.2).
class _TopicsCard extends StatelessWidget {
  const _TopicsCard(this.sectorsByTopic);

  final Map<SectorTopic, int> sectorsByTopic;

  @override
  Widget build(BuildContext context) {
    if (sectorsByTopic.isEmpty) return const SizedBox.shrink();
    return GdrCard.compact(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, MapEntry(key: topic, value: count))
              in sectorsByTopic.entries.indexed) ...[
            if (index > 0)
              const SizedBox(
                height: 1,
                child: ColoredBox(color: AppColors.border),
              ),
            _TopicRow(topic: topic, count: count),
          ],
        ],
      ),
    );
  }
}

class _TopicRow extends StatelessWidget {
  const _TopicRow({required this.topic, required this.count});

  final SectorTopic topic;
  final int count;

  @override
  Widget build(BuildContext context) {
    final sectors = count == 1 ? '1 sector' : '$count sectores';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
      child: Row(
        children: [
          GdrIconBadge(
            icon: topicIcon(topic),
            size: 36,
            background: AppColors.warningBackground,
            foreground: AppColors.warning,
          ),
          const SizedBox(width: AppSpace.md),
          Expanded(child: Text(topic.label, style: AppText.label)),
          Text(sectors, style: AppText.helper),
        ],
      ),
    );
  }
}
