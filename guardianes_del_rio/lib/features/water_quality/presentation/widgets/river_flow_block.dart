import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/domain/entities/river_flow.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_card.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/river_flow_overview.dart';
import '../flow_texts.dart';
import 'danger_scale.dart';
import 'flow_chart.dart';

/// El río elegido en el carrusel, tramo por tramo (ADR-0039 y ADR-0040). Es
/// una estimación de un modelo: el título, la fuente de cada tarjeta y la nota
/// final lo dicen, para que nadie la tome por un sensor.
class RiverFlowBlock extends StatelessWidget {
  const RiverFlowBlock({
    super.key,
    required this.flows,
    required this.riverId,
    required this.riverName,
    required this.onRetry,
  });

  /// Los tramos de todos los ríos.
  final AsyncValue<List<ReachFlow>> flows;
  final String riverId;

  /// "Río Malacatos": el título de la sección.
  final String riverName;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionTitle(riverName, count: 'Estimado'),
      AsyncValueView(
        value: flows,
        onRetry: onRetry,
        // Del tramo que más preocupa al que menos: el primero es el que
        // resume la tarjeta del carrusel.
        data: (all) => switch (RiverFlowOverview.of(riverId, all)) {
          final overview? => _Reaches(reaches: overview.reaches),
          null => _NoFlow(onRetry: onRetry),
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

/// Un tramo, de lo más importante a lo de detalle (E-09): qué tan peligroso
/// está, cuánta agua lleva ahora y su máximo, qué significa y dónde. El
/// gráfico y los días van en "Ver los próximos 3 días".
class _FlowCard extends StatelessWidget {
  const _FlowCard({required this.flow});

  final ReachFlow flow;

  @override
  Widget build(BuildContext context) => GdrCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(capitalized(flow.reach.label), style: AppText.titleTile),
        ),
        const SizedBox(height: AppSpace.xxs),
        Text('Fuente: modelo GEOGLOWS · estimado', style: AppText.helper),
        const SizedBox(height: AppSpace.md),
        DangerScale(level: flow.level),
        const SizedBox(height: AppSpace.md),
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
          title: 'Ver los próximos 3 días',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FlowChart(flow: flow),
              const SizedBox(height: AppSpace.sm),
              _Days(flow: flow),
            ],
          ),
        ),
      ],
    ),
  );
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
