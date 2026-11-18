import 'package:flutter/material.dart';

import '../domain/entities/sector.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'gdr_card.dart';
import 'gdr_chip.dart';
import 'gdr_common.dart';

IconData topicIcon(SectorTopic topic) => switch (topic) {
  SectorTopic.flood => AppIcons.flood,
  SectorTopic.pollution => AppIcons.pollution,
  SectorTopic.landslide => AppIcons.landslide,
};

/// Temas que documenta el sector, siempre en palabras (estándar §12).
class SectorTopicChips extends StatelessWidget {
  const SectorTopicChips(this.topics, {super.key});

  final Set<SectorTopic> topics;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpace.xs,
      runSpacing: AppSpace.xs,
      children: [
        for (final topic in SectorTopic.values)
          if (topics.contains(topic))
            GdrChip(
              topic.label,
              variant: GdrChipVariant.warning,
              icon: topicIcon(topic),
            ),
      ],
    );
  }
}

/// Fila de un sector en listas (mapa y ficha de río).
class SectorTile extends StatelessWidget {
  const SectorTile({
    super.key,
    required this.sector,
    required this.onTap,
    this.selected = false,
  });

  final Sector sector;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return GdrCard(
      variant: selected ? GdrCardVariant.highlighted : GdrCardVariant.compact,
      padding: const EdgeInsets.all(AppSpace.md),
      onTap: onTap,
      child: Row(
        children: [
          GdrIconBadge(
            icon: AppIcons.pin,
            size: 40,
            background: selected ? AppColors.lime : AppColors.tint,
          ),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(sector.shortName, style: AppText.titleTile),
                const SizedBox(height: 1),
                Text(
                  '${sector.zone.label} · ${sector.species.length} especies',
                  style: AppText.helper,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.xs),
          const Icon(
            AppIcons.chevronRight,
            size: 18,
            color: AppColors.textMuted,
          ),
        ],
      ),
    );
  }
}

/// Muestra con claridad de dónde sale un dato (SECURITY.md §8).
class EditorialSourceNote extends StatelessWidget {
  const EditorialSourceNote({super.key});

  @override
  Widget build(BuildContext context) {
    return const GdrFootnote(
      'Fuente: Periódico General «Alojario», Taller de proyectos urbano '
      'arquitectónicos II (enero de 2026). No son mediciones en vivo.',
    );
  }
}
