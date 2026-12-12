import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/domain/entities/flood_alert.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_card.dart';
import '../../../../core/widgets/gdr_chip.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/river_flow.dart';
import '../flow_texts.dart';
import 'flow_chart.dart';

/// Cuánta agua lleva el río elegido, tramo por tramo (ADR-0039). Es una
/// estimación de un modelo: el título, la fuente de cada tarjeta y la nota
/// final lo dicen, para que nadie la tome por un sensor.
class RiverFlowBlock extends StatelessWidget {
  const RiverFlowBlock({
    super.key,
    required this.flows,
    required this.riverId,
    required this.onRetry,
  });

  /// Los tramos de todos los ríos.
  final AsyncValue<List<ReachFlow>> flows;
  final String riverId;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SectionTitle('Cuánta agua lleva', count: 'Estimado'),
      AsyncValueView(
        value: flows,
        onRetry: onRetry,
        data: (all) {
          final reaches = [
            for (final flow in all)
              if (flow.reach.riverId == riverId) flow,
          ];
          return reaches.isEmpty
              ? _NoFlow(onRetry: onRetry)
              : _Reaches(reaches: reaches);
        },
      ),
    ],
  );
}

class _Reaches extends StatelessWidget {
  const _Reaches({required this.reaches});

  final List<ReachFlow> reaches;

  @override
  Widget build(BuildContext context) {
    // Cada tramo se guarda por separado: si uno se quedó atrás, manda su fecha.
    final oldest = reaches.reduce(
      (a, b) => b.reach.updatedAt.isBefore(a.reach.updatedAt) ? b : a,
    );
    final checked = momentText(oldest.reach.updatedAt.toLocal(), oldest.now);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (oldest.isStale) ...[
          InfoBox(
            tone: InfoBoxTone.warning,
            title: 'Este pronóstico está atrasado',
            message:
                'Es de $checked y puede haber cambiado. Si llueve fuerte, '
                'mantente lejos de la orilla.',
          ),
          const SizedBox(height: AppSpace.md),
        ],
        for (final flow in reaches) ...[
          _FlowCard(flow: flow),
          const SizedBox(height: AppSpace.md),
        ],
        GdrFootnote(
          'Caudal que calcula un modelo con el pronóstico del clima, '
          'consultado $checked. No es un sensor ni un dato oficial, y puede '
          'equivocarse. «Vigilancia» es el caudal de una crecida que ocurre '
          'cada 2 años en promedio, y «Alerta», el de una de cada 5. Contiene '
          'información del GEOGLOWS ECMWF Streamflow Service (CC BY 4.0).',
        ),
      ],
    );
  }
}

/// Tarjeta de índice (§9, Detalle de datos): título y estado en texto, fuente,
/// dos métricas, el gráfico y qué significa.
class _FlowCard extends StatelessWidget {
  const _FlowCard({required this.flow});

  final ReachFlow flow;

  @override
  Widget build(BuildContext context) {
    // Los mismos chips que las alertas. Sin crecida no va en verde: que el
    // modelo no la vea no quiere decir que el río sea seguro.
    final status = switch (flow.level) {
      FloodLevel.warning => const GdrChip(
        'Alerta',
        variant: GdrChipVariant.warning,
        icon: AppIcons.warning,
      ),
      FloodLevel.watch => const GdrChip('Vigilancia', icon: AppIcons.warning),
      null => const GdrChip('Sin crecida prevista'),
    };
    return GdrCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpace.xs,
            runSpacing: AppSpace.xs,
            children: [
              Semantics(
                header: true,
                child: Text(
                  capitalized(flow.reach.label),
                  style: AppText.titleTile,
                ),
              ),
              status,
            ],
          ),
          const SizedBox(height: AppSpace.xxs),
          Text('Fuente: modelo GEOGLOWS · estimado', style: AppText.helper),
          const SizedBox(height: AppSpace.sm),
          GdrRow(
            children: [
              GdrMetric(
                value: formatFlow(flow.current.flow),
                unit: 'm³/s',
                label: 'ahora, según el modelo',
              ),
              GdrMetric(
                value: formatFlow(flow.peak.flow),
                unit: 'm³/s',
                label: 'máximo, ${peakMomentText(flow)}',
              ),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          FlowChart(flow: flow),
          const SizedBox(height: AppSpace.sm),
          Text(
            flowSummary(flow),
            style: AppText.body.copyWith(color: AppColors.textBody),
          ),
          if (flow.sectorNames.isNotEmpty) ...[
            const SizedBox(height: AppSpace.xs),
            Text(
              'Sectores cercanos: ${flow.sectorNames.join(', ')}.',
              style: AppText.helper,
            ),
          ],
          MoreInfo(
            title: 'Ver día por día',
            child: _Days(flow: flow),
          ),
        ],
      ),
    );
  }
}

/// Los mismos datos del gráfico en texto, con el mínimo y el máximo de cada
/// día.
class _Days extends StatelessWidget {
  const _Days({required this.flow});

  final ReachFlow flow;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final day in flow.days)
        MergeSemantics(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.xxs),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    capitalized(dayName(day.day, flow.now)),
                    style: AppText.body,
                  ),
                ),
                Text(dayFlowText(day), style: AppText.label),
              ],
            ),
          ),
        ),
    ],
  );
}

/// El río no tiene pronóstico: no se pudo leer o el servidor todavía no lo
/// guardó.
class _NoFlow extends StatelessWidget {
  const _NoFlow({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const InfoBox(
        icon: AppIcons.drop,
        title: 'Sin caudal por ahora',
        message:
            'No tenemos el pronóstico de este río. Revisa tu conexión o '
            'vuelve más tarde.',
      ),
      GdrTextLink(label: 'Intentar otra vez', onPressed: onRetry),
    ],
  );
}
