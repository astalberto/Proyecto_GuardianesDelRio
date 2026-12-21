import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/domain/entities/sector.dart';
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
import '../../../../core/widgets/gdr_nav_list.dart';
import '../../../../core/widgets/gdr_pressable.dart';
import '../../../../core/widgets/gdr_segmented_filters.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../../core/widgets/sector_widgets.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/river_details.dart';
import '../../rivers_providers.dart';

enum _SectorTab {
  story('Historia'),
  nature('Naturaleza'),
  care('Cuidados'),
  voices('Voces');

  const _SectorTab(this.label);

  final String label;
}

/// Ficha de sector: primero lo esencial para niños y, en cada pestaña, el
/// detalle del periódico para quien quiera saber más (plan §2.2).
class SectorDetailScreen extends ConsumerStatefulWidget {
  const SectorDetailScreen({super.key, required this.sectorId});

  final String sectorId;

  @override
  ConsumerState<SectorDetailScreen> createState() => _SectorDetailScreenState();
}

class _SectorDetailScreenState extends ConsumerState<SectorDetailScreen> {
  var _tab = _SectorTab.story;

  @override
  Widget build(BuildContext context) {
    final provider = sectorDetailViewModelProvider(widget.sectorId);
    final detail = ref.watch(provider);
    final sector = detail.value?.sector;
    return GdrScreen(
      children: [
        ScreenHeader(
          backLabel: 'Mapa de los ríos',
          backLocation: AppRoutes.map,
          overline: sector?.zone.label ?? 'Ficha de sector',
          title: sector?.shortName ?? 'Sector',
        ),
        AsyncValueView(
          value: detail,
          onRetry: () => ref.invalidate(provider),
          exitLabel: 'Volver al mapa',
          exitLocation: AppRoutes.map,
          data: (detail) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SectorHero(detail),
              if (detail.sector.lessonId case final lessonId?) ...[
                const SizedBox(height: AppSpace.md),
                GdrNavList(
                  items: [
                    GdrNavItem(
                      label: 'Lección de este sector',
                      icon: AppIcons.book,
                      onTap: () => context.go(AppRoutes.lesson(lessonId)),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: AppSpace.lg),
              GdrSegmentedFilters<_SectorTab>(
                padding: EdgeInsets.zero,
                selected: _tab,
                onSelected: (tab) => setState(() => _tab = tab),
                options: [
                  for (final tab in _SectorTab.values)
                    GdrFilterOption(tab, tab.label),
                ],
              ),
              const SizedBox(height: AppSpace.md),
              switch (_tab) {
                _SectorTab.story => _StoryTab(detail.sector),
                _SectorTab.nature => _NatureTab(detail.sector),
                _SectorTab.care => _CareTab(detail.sector),
                _SectorTab.voices => _VoicesTab(detail.sector),
              },
            ],
          ),
        ),
      ],
    );
  }
}

class _SectorHero extends StatelessWidget {
  const _SectorHero(this.detail);

  final SectorDetail detail;

  @override
  Widget build(BuildContext context) {
    final sector = detail.sector;
    return GdrCard.hero(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpace.xs,
            runSpacing: AppSpace.xs,
            children: [
              for (final river in detail.rivers)
                GdrPressable(
                  onTap: () => context.go(AppRoutes.river(river.id)),
                  borderRadius: AppRadius.brPill,
                  semanticLabel: 'Ver ${river.name}',
                  child: ExcludeSemantics(
                    child: GdrChip(
                      '${river.name} →',
                      variant: GdrChipVariant.onDark,
                      icon: AppIcons.waves,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          Text(
            sector.summary,
            style: AppText.reading.copyWith(color: AppColors.onDark),
          ),
          const SizedBox(height: AppSpace.lg),
          GdrRow(
            children: [
              GdrMetric(
                value: '${sector.species.length}',
                label: 'especies',
                onDark: true,
              ),
              GdrMetric(
                value: '${sector.coveredServices}/${sector.coverage.length}',
                label: 'servicios básicos',
                onDark: true,
              ),
              GdrMetric(
                value: '${sector.testimonies.length}',
                label: 'voces',
                onDark: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StoryTab extends StatelessWidget {
  const _StoryTab(this.sector);

  final Sector sector;

  @override
  Widget build(BuildContext context) {
    // Una sección sin texto todavía no se muestra, ni se cuenta.
    final sections = [
      for (final section in sector.sections)
        if (section.paragraphs.isNotEmpty || section.items.isNotEmpty) section,
    ];
    // En varios sectores el titular es el de la primera sección.
    final repeatsHeadline =
        sections.isNotEmpty &&
        sections.first.title.trim() == sector.headline.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InfoBox(
          title: '¿Sabías que…?',
          icon: AppIcons.idea,
          message: sector.funFact,
        ),
        const SizedBox(height: AppSpace.block),
        SectionTitle('Del periódico', count: '${sections.length}'),
        if (!repeatsHeadline) ...[
          Text(sector.headline, style: AppText.titleTile),
          const SizedBox(height: AppSpace.sm),
        ],
        _SectionsCard(sections),
        // Los titulares son detalle del periódico: van plegados (E-12).
        if (sector.news.isNotEmpty) ...[
          const SizedBox(height: AppSpace.xs),
          MoreInfo(
            title: sector.news.length == 1
                ? 'Ver el titular del periódico'
                : 'Ver los ${sector.news.length} titulares del periódico',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final news in sector.news)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpace.xs),
                    child: GdrCard.compact(
                      padding: const EdgeInsets.all(AppSpace.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(news.headline, style: AppText.label),
                          if (news.body case final body?) ...[
                            const SizedBox(height: AppSpace.xxs),
                            Text(body, style: AppText.body),
                          ],
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpace.md),
        const EditorialSourceNote(),
      ],
    );
  }
}

/// Las secciones del periódico, plegadas, en una sola tarjeta con la línea de
/// borde entre una y otra (§6.2), en vez de una tarjeta por sección. Se ven
/// las 3 primeras y "Ver las 8" muestra el resto (E-12).
class _SectionsCard extends StatefulWidget {
  const _SectionsCard(this.sections);

  final List<SectorSection> sections;

  /// Las que se ven antes de "Ver las…".
  static const firstShown = 3;

  @override
  State<_SectionsCard> createState() => _SectionsCardState();
}

class _SectionsCardState extends State<_SectionsCard> {
  var _all = false;

  @override
  Widget build(BuildContext context) {
    final sections = widget.sections;
    if (sections.isEmpty) return const SizedBox.shrink();
    final hidden = sections.length - _SectionsCard.firstShown;
    final shown = _all || hidden <= 0
        ? sections
        : sections.take(_SectionsCard.firstShown);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GdrCard.compact(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.md,
            vertical: 2,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, section) in shown.indexed) ...[
                if (index > 0)
                  const SizedBox(
                    height: 1,
                    child: ColoredBox(color: AppColors.border),
                  ),
                _SectionItem(section),
              ],
            ],
          ),
        ),
        if (!_all && hidden > 0)
          GdrTextLink(
            label: 'Ver las ${sections.length} secciones',
            onPressed: () => setState(() => _all = true),
          ),
      ],
    );
  }
}

class _SectionItem extends StatelessWidget {
  const _SectionItem(this.section);

  final SectorSection section;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: MoreInfo(
        title: section.title,
        child: Padding(
          padding: const EdgeInsets.only(bottom: AppSpace.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final paragraph in section.paragraphs) ...[
                Text(
                  paragraph,
                  style: AppText.body.copyWith(
                    fontSize: 14,
                    color: AppColors.textBody,
                  ),
                ),
                const SizedBox(height: AppSpace.xs),
              ],
              for (final item in section.items)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpace.xxs),
                  child: Text('• $item', style: AppText.body),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NatureTab extends StatelessWidget {
  const _NatureTab(this.sector);

  final Sector sector;

  @override
  Widget build(BuildContext context) {
    final flora = [
      for (final item in sector.species)
        if (item.kind == SpeciesKind.flora) item,
    ];
    final fauna = [
      for (final item in sector.species)
        if (item.kind == SpeciesKind.fauna) item,
    ];
    final hasToxic = sector.species.any((item) => item.toxic);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasToxic) ...[
          const InfoBox(
            tone: InfoBoxTone.warning,
            title: 'Mira, pero no toques',
            message:
                'Algunas plantas de este sector son tóxicas. Si ves una, no '
                'la toques ni la arranques: mírala de lejos.',
          ),
          const SizedBox(height: AppSpace.block),
        ],
        if (flora.isNotEmpty) ...[
          SectionTitle('Flora', count: '${flora.length}'),
          for (final item in flora) _SpeciesRow(item, icon: AppIcons.leaf),
        ],
        if (fauna.isNotEmpty) ...[
          const SizedBox(height: AppSpace.md),
          SectionTitle('Fauna', count: '${fauna.length}'),
          for (final item in fauna) _SpeciesRow(item, icon: AppIcons.bird),
        ],
        const SizedBox(height: AppSpace.md),
        const EditorialSourceNote(),
      ],
    );
  }
}

class _SpeciesRow extends StatelessWidget {
  const _SpeciesRow(this.species, {required this.icon});

  final SectorSpecies species;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final details = [?species.scientificName, ?species.origin].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.xs),
      child: GdrCard.compact(
        padding: const EdgeInsets.all(AppSpace.md),
        child: Row(
          children: [
            GdrIconBadge(icon: icon, size: 36),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(species.commonName, style: AppText.label),
                  if (details.isNotEmpty) Text(details, style: AppText.helper),
                ],
              ),
            ),
            if (species.toxic)
              const GdrChip(
                'Tóxica',
                variant: GdrChipVariant.warning,
                icon: AppIcons.warning,
              ),
          ],
        ),
      ),
    );
  }
}

class _CareTab extends StatelessWidget {
  const _CareTab(this.sector);

  final Sector sector;

  @override
  Widget build(BuildContext context) {
    final treatment = sector.waterTreatment;
    final rainfall = sector.rainfallEvent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InfoBox(
          tone: InfoBoxTone.safety,
          title: 'Qué puedes hacer tú',
          message: sector.careTip,
        ),
        const SizedBox(height: AppSpace.block),
        if (sector.topics.isNotEmpty) ...[
          const SectionTitle('Temas de este sector'),
          SectorTopicChips(sector.topics),
          const SizedBox(height: AppSpace.block),
        ],
        const SectionTitle('Servicios básicos'),
        GdrCard.compact(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.md,
            vertical: AppSpace.xs,
          ),
          child: Column(
            children: [
              for (final service in BasicService.values)
                _ServiceRow(
                  service: service,
                  covered: sector.coverage[service] ?? false,
                ),
            ],
          ),
        ),
        if (treatment != null) ...[
          const SizedBox(height: AppSpace.md),
          InfoBox(
            icon: AppIcons.waves,
            title: 'Agua que se limpia',
            message:
                'El ${treatment.treatedPct} % de las aguas residuales pasa por '
                'tratamiento. El ${treatment.untreatedPct} % llega al río sin '
                'limpiarse.',
          ),
        ],
        if (rainfall != null) ...[
          const SizedBox(height: AppSpace.md),
          InfoBox(
            icon: AppIcons.flood,
            title: 'Una lluvia que se recuerda',
            message:
                'El ${formatLongDate(rainfall.date)} cayeron '
                '${rainfall.litersPerSquareMeter.toStringAsFixed(1)} litros '
                'por metro cuadrado en 24 horas.',
          ),
        ],
        if (sector.issues.isNotEmpty) ...[
          const SizedBox(height: AppSpace.md),
          GdrCard.compact(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.md,
              vertical: 2,
            ),
            child: MoreInfo(
              title: 'Problemas que señala el periódico',
              child: Padding(
                padding: const EdgeInsets.only(bottom: AppSpace.md),
                child: Wrap(
                  spacing: AppSpace.xs,
                  runSpacing: AppSpace.xs,
                  children: [for (final issue in sector.issues) GdrChip(issue)],
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: AppSpace.block),
        GdrButton(
          label: 'Crear un reporte aquí',
          icon: AppIcons.report,
          onPressed: () => context.go(AppRoutes.newReportAt(sector.id)),
        ),
        const SizedBox(height: AppSpace.lg),
        const EditorialSourceNote(),
      ],
    );
  }
}

class _ServiceRow extends StatelessWidget {
  const _ServiceRow({required this.service, required this.covered});

  final BasicService service;
  final bool covered;

  @override
  Widget build(BuildContext context) {
    final color = covered ? AppColors.success : AppColors.warning;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
      child: Row(
        children: [
          Icon(
            covered ? AppIcons.checkCircle : AppIcons.warning,
            size: 18,
            color: color,
          ),
          const SizedBox(width: AppSpace.sm),
          Expanded(
            child: Text(
              service.label,
              style: AppText.body.copyWith(color: AppColors.textBody),
            ),
          ),
          Text(
            covered ? 'Tiene' : 'Falta',
            style: AppText.chip.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

class _VoicesTab extends StatelessWidget {
  const _VoicesTab(this.sector);

  final Sector sector;

  @override
  Widget build(BuildContext context) {
    final open = sector.openTestimonies;
    final others = [
      for (final testimony in sector.testimonies)
        if (testimony.sensitive) testimony,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle('Lo que cuentan sus vecinos', count: '${open.length}'),
        if (open.isEmpty)
          const InfoBox(
            message: 'Las voces de este sector están en "Saber más".',
          ),
        for (final testimony in open) _TestimonyCard(testimony),
        if (others.isNotEmpty) ...[
          const SizedBox(height: AppSpace.xs),
          MoreInfo(
            title: 'Saber más: otras voces',
            child: Column(
              children: [
                for (final testimony in others) _TestimonyCard(testimony),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpace.md),
        const EditorialSourceNote(),
      ],
    );
  }
}

class _TestimonyCard extends StatelessWidget {
  const _TestimonyCard(this.testimony);

  final SectorTestimony testimony;

  @override
  Widget build(BuildContext context) {
    final speaker = [?testimony.speaker, ?testimony.role].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.xs),
      child: GdrCard.compact(
        padding: const EdgeInsets.all(AppSpace.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(AppIcons.quote, size: 18, color: AppColors.teal),
            const SizedBox(width: AppSpace.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '«${testimony.quote}»',
                    style: AppText.body.copyWith(
                      fontSize: 14,
                      color: AppColors.textBody,
                    ),
                  ),
                  if (speaker.isNotEmpty) ...[
                    const SizedBox(height: AppSpace.xxs),
                    Text(speaker, style: AppText.helper),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
