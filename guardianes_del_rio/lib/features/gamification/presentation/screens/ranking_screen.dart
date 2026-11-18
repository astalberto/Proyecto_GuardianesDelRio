import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/gdr_card.dart';
import '../../../../core/widgets/gdr_chip.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/ranking.dart';
import '../viewmodels/ranking_viewmodel.dart';

/// Ranking seudonimizado (estándar §8.11): podio en lima, la fila propia
/// resaltada y la nota de privacidad obligatoria al pie.
class RankingScreen extends ConsumerWidget {
  const RankingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ranking = ref.watch(rankingViewModelProvider);
    return GdrScreen(
      children: [
        const ScreenHeader(
          backLabel: 'Perfil y progreso',
          backLocation: AppRoutes.profile,
          overline: 'Tu colección',
          title: 'Ranking',
          description:
              'Guardianes que más Gotas XP han sumado cuidando el río.',
        ),
        AsyncValueView(
          value: ranking,
          onRetry: () => ref.invalidate(rankingViewModelProvider),
          exitLabel: 'Volver a Perfil',
          exitLocation: AppRoutes.profile,
          data: (ranking) => _RankingBody(ranking),
        ),
        const InfoBox(
          tone: InfoBoxTone.safety,
          title: 'Tu privacidad',
          message:
              'El ranking solo muestra alias y Gotas XP. Nunca tu nombre, tu '
              'foto ni tu ubicación.',
        ),
      ],
    );
  }
}

class _RankingBody extends StatelessWidget {
  const _RankingBody(this.ranking);

  final Ranking ranking;

  @override
  Widget build(BuildContext context) {
    final player = ranking.currentPlayer;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (player != null) ...[
          GdrRow(
            children: [
              GdrMetric(value: '#${player.position}', label: 'tu posición'),
              GdrMetric(
                value: formatThousands(player.points),
                unit: 'XP',
                label: 'tus Gotas XP',
              ),
            ],
          ),
          const SizedBox(height: AppSpace.block),
        ],
        SectionTitle(
          'Clasificación',
          count: ranking.entries.length == 1
              ? '1 guardián'
              : '${ranking.entries.length} guardianes',
        ),
        for (final (index, entry) in ranking.entries.indexed) ...[
          if (index > 0) const SizedBox(height: AppSpace.sm),
          _RankingRow(entry),
        ],
        if (ranking.isSample) ...[
          const SizedBox(height: AppSpace.md),
          const GdrFootnote(
            'Vista de ejemplo: los demás guardianes son de muestra hasta que '
            'existan las cuentas escolares. Tus Gotas XP sí son reales.',
          ),
        ],
      ],
    );
  }
}

class _RankingRow extends StatelessWidget {
  const _RankingRow(this.entry);

  final RankingEntry entry;

  @override
  Widget build(BuildContext context) {
    final podium = entry.position <= 3;
    final points = formatThousands(entry.points);
    return Semantics(
      container: true,
      label:
          'Puesto ${entry.position}: ${entry.alias}'
          '${entry.isCurrentPlayer ? ' (tú)' : ''}, $points Gotas XP',
      child: ExcludeSemantics(
        child: GdrCard(
          variant: entry.isCurrentPlayer
              ? GdrCardVariant.highlighted
              : GdrCardVariant.compact,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.lg,
            vertical: AppSpace.md,
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: podium ? AppColors.lime : AppColors.tint,
                  shape: BoxShape.circle,
                ),
                child: Text('${entry.position}', style: AppText.label),
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Text(
                  entry.alias,
                  style: AppText.titleTile.copyWith(fontSize: 15),
                ),
              ),
              if (entry.isCurrentPlayer) ...[
                const GdrChip('Tú', variant: GdrChipVariant.reward),
                const SizedBox(width: AppSpace.xs),
              ],
              Text(
                '$points XP',
                style: AppText.label.copyWith(
                  color: AppColors.teal,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
