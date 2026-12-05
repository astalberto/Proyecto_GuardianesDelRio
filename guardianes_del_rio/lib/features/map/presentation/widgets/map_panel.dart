import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/domain/entities/river.dart';
import '../../../../core/domain/entities/sector.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/gdr_pressable.dart';
import '../../../../core/widgets/map/river_map.dart';
import '../../../../core/widgets/report_category_icon.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../../core/widgets/sector_widgets.dart';
import '../../domain/public_report.dart';
import '../viewmodels/map_viewmodel.dart';

/// Panel inferior del mapa. Sin selección lista ríos y sectores, que además es
/// la forma de recorrer el mapa con lector de pantalla.
class MapPanel extends StatelessWidget {
  const MapPanel({
    super.key,
    required this.state,
    required this.scrollController,
    required this.onSelectSector,
    required this.onSelectRiver,
    required this.onClose,
  });

  final MapUiState state;
  final ScrollController scrollController;
  final ValueChanged<String> onSelectSector;
  final ValueChanged<String> onSelectRiver;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final sector = state.selectedSector;
    final river = state.selectedRiver;
    final content = sector != null
        ? _SectorSummary(
            key: ValueKey(sector.id),
            sector: sector,
            rivers: [
              for (final id in sector.riverIds) ?state.content.riverById(id),
            ],
            reports: state.content.reportsOf(sector.id),
            onClose: onClose,
          )
        : river != null
        ? _RiverSummary(
            key: ValueKey(river.id),
            river: river,
            sectors: state.content.sectorsOfRiver(river.id),
            onSelectSector: onSelectSector,
            onClose: onClose,
          )
        : _Overview(
            state: state,
            onSelectSector: onSelectSector,
            onSelectRiver: onSelectRiver,
          );
    return Material(
      color: AppColors.surface,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.screen),
        ),
      ),
      shadowColor: AppColors.navy,
      clipBehavior: Clip.antiAlias,
      child: ListView(
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(
          AppSpace.screen,
          0,
          AppSpace.screen,
          AppSpace.xxxl,
        ),
        children: [
          const _DragHandle(),
          AnimatedSwitcher(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : AppMotion.fast,
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.topCenter,
              children: [...previous, ?current],
            ),
            child: content,
          ),
        ],
      ),
    );
  }
}

class _DragHandle extends StatelessWidget {
  const _DragHandle();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
        child: Center(
          child: Container(
            width: 40,
            height: 4,
            decoration: const BoxDecoration(
              color: AppColors.border,
              borderRadius: AppRadius.brPill,
            ),
          ),
        ),
      ),
    );
  }
}

class _Overview extends StatelessWidget {
  const _Overview({
    required this.state,
    required this.onSelectSector,
    required this.onSelectRiver,
  });

  final MapUiState state;
  final ValueChanged<String> onSelectSector;
  final ValueChanged<String> onSelectRiver;

  @override
  Widget build(BuildContext context) {
    final sectors = state.visibleSectors;
    final topic = state.topic;
    final reportsOnly = state.reportsOnly;
    final floodAlert = state.showsFloodAlert;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          reportsOnly
              ? 'Sectores con reportes aprobados'
              : floodAlert
              ? 'Sectores con una alerta vigente'
              : topic == null
              ? 'Toca un río o un hito'
              : 'Sectores con este tema',
          style: AppText.titleTile,
        ),
        if (reportsOnly) ...[
          const SizedBox(height: AppSpace.xs),
          const ApprovedReportsLegend(),
        ],
        if (floodAlert) ...[
          const SizedBox(height: AppSpace.xs),
          const InfoBox(
            tone: InfoBoxTone.warning,
            message:
                'Hay una alerta de crecida vigente: resaltamos los sectores '
                'que cubre. Mira el río desde un lugar alto y seguro.',
          ),
          GdrTextLink(
            label: 'Ver qué hacer',
            arrow: true,
            onPressed: () => context.go(AppRoutes.waterQuality),
          ),
        ],
        const SizedBox(height: AppSpace.sm),
        Row(
          children: [
            for (final (index, river) in state.content.rivers.indexed) ...[
              if (index > 0) const SizedBox(width: AppSpace.xs),
              Expanded(
                child: _RiverButton(
                  river: river,
                  onTap: () => onSelectRiver(river.id),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpace.xxl),
        SectionTitle(
          reportsOnly
              ? 'Reportes'
              : topic == null
              ? 'Sectores'
              : topic.label,
          count: '${sectors.length}',
        ),
        if (reportsOnly && sectors.isEmpty)
          Text(
            'Todavía no hay reportes aprobados. Cuando la moderación apruebe '
            'uno, aparece aquí.',
            style: AppText.body,
          ),
        for (final sector in sectors)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.xs),
            child: SectorTile(
              sector: sector,
              onTap: () => onSelectSector(sector.id),
            ),
          ),
        const SizedBox(height: AppSpace.xs),
        const GdrFootnote(
          'Los hitos marcan puntos aproximados del río. Mapa © Mapbox © '
          'OpenStreetMap.',
        ),
      ],
    );
  }
}

class _RiverButton extends StatelessWidget {
  const _RiverButton({required this.river, required this.onTap});

  final River river;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GdrPressable(
      onTap: onTap,
      borderRadius: AppRadius.brMd,
      semanticLabel: 'Ver ${river.name}',
      decoration: BoxDecoration(
        color: AppColors.tint,
        borderRadius: AppRadius.brMd,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.xs),
          child: ExcludeSemantics(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: riverColor(river.id),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                // Con texto grande se reduce para no cortar el nombre (plan §2.1).
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      river.shortName,
                      maxLines: 1,
                      style: AppText.label,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PanelTitle extends StatelessWidget {
  const _PanelTitle({
    required this.title,
    required this.subtitle,
    required this.onClose,
  });

  final String title;
  final String subtitle;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(title, style: AppText.titleFeature),
              ),
              Text(subtitle, style: AppText.body),
            ],
          ),
        ),
        const SizedBox(width: AppSpace.xs),
        GdrPressable(
          onTap: onClose,
          borderRadius: AppRadius.brPill,
          semanticLabel: 'Cerrar',
          child: const SizedBox.square(
            dimension: 44,
            child: ExcludeSemantics(
              child: Icon(AppIcons.close, size: 20, color: AppColors.textMuted),
            ),
          ),
        ),
      ],
    );
  }
}

/// Leyenda de la capa de reportes (estándar §7.3).
class ApprovedReportsLegend extends StatelessWidget {
  const ApprovedReportsLegend({super.key});

  @override
  Widget build(BuildContext context) => const GdrFootnote(
    'Reportes revisados por la moderación, ubicados por sector. Nunca se '
    'muestra quién los envió.',
  );
}

class _SectorSummary extends StatelessWidget {
  const _SectorSummary({
    super.key,
    required this.sector,
    required this.rivers,
    required this.onClose,
    this.reports = const [],
  });

  final Sector sector;
  final List<River> rivers;
  final VoidCallback onClose;
  final List<PublicReport> reports;

  /// Los más recientes; el resto se cuenta en el título.
  static const _maxListed = 5;

  @override
  Widget build(BuildContext context) {
    final riverNames = rivers.map((river) => river.name).join(' y ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PanelTitle(
          title: sector.shortName,
          subtitle: '${sector.zone.label} · $riverNames',
          onClose: onClose,
        ),
        const SizedBox(height: AppSpace.sm),
        SectorTopicChips(sector.topics),
        const SizedBox(height: AppSpace.md),
        GdrRow(
          children: [
            GdrMetric(value: '${sector.species.length}', label: 'especies'),
            GdrMetric(
              value: '${sector.coveredServices}/${sector.coverage.length}',
              label: 'servicios básicos',
            ),
            GdrMetric(value: '${sector.testimonies.length}', label: 'voces'),
          ],
        ),
        const SizedBox(height: AppSpace.md),
        Text(
          sector.summary,
          style: AppText.body.copyWith(color: AppColors.textBody, fontSize: 14),
        ),
        if (reports.isNotEmpty) ...[
          const SizedBox(height: AppSpace.lg),
          SectionTitle('Reportes aprobados', count: '${reports.length}'),
          for (final report in reports.take(_maxListed))
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.xs),
              child: Row(
                children: [
                  GdrIconBadge(icon: reportCategoryIcon(report.category)),
                  const SizedBox(width: AppSpace.md),
                  Expanded(
                    child: Text(
                      '${report.category.label} · ${report.statusLabel} · '
                      '${formatLongDate(report.updatedAt)}',
                      style: AppText.body,
                    ),
                  ),
                ],
              ),
            ),
          const ApprovedReportsLegend(),
        ],
        const SizedBox(height: AppSpace.lg),
        GdrButton(
          label: 'Ver ficha del sector',
          arrow: true,
          onPressed: () => context.go(AppRoutes.sector(sector.id)),
        ),
        const SizedBox(height: AppSpace.md),
        GdrButton.secondary(
          label: 'Crear reporte en este sector',
          onPressed: () => context.go(AppRoutes.newReportAt(sector.id)),
        ),
        for (final river in rivers)
          Center(
            child: GdrTextLink(
              label: 'Ver ${river.name}',
              arrow: true,
              onPressed: () => context.go(AppRoutes.river(river.id)),
            ),
          ),
        const SizedBox(height: AppSpace.xs),
        const EditorialSourceNote(),
      ],
    );
  }
}

class _RiverSummary extends StatelessWidget {
  const _RiverSummary({
    super.key,
    required this.river,
    required this.sectors,
    required this.onSelectSector,
    required this.onClose,
  });

  final River river;
  final List<Sector> sectors;
  final ValueChanged<String> onSelectSector;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PanelTitle(
          title: river.name,
          subtitle: sectors.length == 1
              ? '1 sector en el recorrido'
              : '${sectors.length} sectores en el recorrido',
          onClose: onClose,
        ),
        const SizedBox(height: AppSpace.md),
        GdrRow(
          children: [
            GdrMetric(value: '${sectors.length}', label: 'sectores'),
            GdrMetric(
              value: '${countDistinctSpecies(sectors)}',
              label: 'especies registradas',
            ),
          ],
        ),
        const SizedBox(height: AppSpace.md),
        Text(
          river.summary,
          style: AppText.body.copyWith(color: AppColors.textBody, fontSize: 14),
        ),
        const SizedBox(height: AppSpace.lg),
        GdrButton(
          label: 'Ver detalle del río',
          arrow: true,
          onPressed: () => context.go(AppRoutes.river(river.id)),
        ),
        const SizedBox(height: AppSpace.xxl),
        SectionTitle('Sectores', count: '${sectors.length}'),
        for (final sector in sectors)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.xs),
            child: SectorTile(
              sector: sector,
              onTap: () => onSelectSector(sector.id),
            ),
          ),
      ],
    );
  }
}
