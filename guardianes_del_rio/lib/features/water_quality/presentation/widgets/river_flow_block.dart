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
import '../../../../core/widgets/gdr_form.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/river_flow_overview.dart';
import '../flow_texts.dart';
import 'danger_scale.dart';
import 'flow_chart.dart';

/// El caudal del río elegido en el carrusel (ADR-0039 y ADR-0040), un tramo a
/// la vez (E-13): si el río tiene varios, se eligen con una píldora y empieza
/// el que más preocupa, el mismo que resume la tarjeta del carrusel. Es una
/// estimación de un modelo: la tarjeta y la nota final lo dicen, para que
/// nadie la tome por un sensor.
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
  Widget build(BuildContext context) => AsyncValueView(
    value: flows,
    onRetry: onRetry,
    // Del tramo que más preocupa al que menos.
    data: (all) => switch (RiverFlowOverview.of(riverId, all)) {
      // Otro río empieza otra vez por su primer tramo.
      final overview? => _Reaches(
        key: ValueKey(riverId),
        reaches: overview.reaches,
      ),
      null => _NoFlow(onRetry: onRetry),
    },
  );
}

class _Reaches extends StatefulWidget {
  const _Reaches({super.key, required this.reaches});

  final List<ReachFlow> reaches;

  @override
  State<_Reaches> createState() => _ReachesState();
}

class _ReachesState extends State<_Reaches> {
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    final reaches = widget.reaches;
    final selected = reaches.firstWhere(
      (flow) => flow.reach.id == _selectedId,
      orElse: () => reaches.first,
    );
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
        if (reaches.length > 1) ...[
          Wrap(
            spacing: AppSpace.xs,
            runSpacing: AppSpace.xs,
            children: [
              for (final flow in reaches)
                GdrChoicePill(
                  label: reachPlace(flow.reach.label),
                  selected: flow.reach.id == selected.reach.id,
                  onTap: () => setState(() => _selectedId = flow.reach.id),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
        ],
        _FlowCard(flow: selected),
        const SizedBox(height: AppSpace.md),
        // Lo que no puede faltar, a la vista: que es un modelo, no un sensor,
        // y la licencia. Qué es cada nivel va plegado (E-12).
        GdrFootnote(
          'Lo calcula un modelo con el pronóstico del clima, consultado '
          '$checked. No es un sensor ni un dato oficial, y puede equivocarse. '
          'Contiene información del GEOGLOWS ECMWF Streamflow Service '
          '(CC BY 4.0).',
        ),
        const MoreInfo(
          title: '¿Qué son la vigilancia y la alerta?',
          child: GdrFootnote(
            '«Vigilancia» es el caudal de una crecida que ocurre cada 2 años '
            'en promedio, y «Alerta», el de una de cada 5. Una lluvia fuerte '
            'puede cambiar el pronóstico de un día para otro.',
          ),
        ),
      ],
    );
  }
}

/// Un tramo, de lo más importante a lo de detalle (E-09 y E-12): qué tan
/// peligroso está, cuánta agua lleva ahora y su máximo, y qué significa en una
/// o dos frases. El gráfico, los días, los sectores cercanos y la fuente van
/// en "Ver los próximos 3 días".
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
        const SizedBox(height: AppSpace.sm),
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
        MoreInfo(
          title: 'Ver los próximos 3 días',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FlowChart(flow: flow),
              const SizedBox(height: AppSpace.sm),
              _Days(flow: flow),
              const SizedBox(height: AppSpace.sm),
              if (flow.sectorNames.isNotEmpty) ...[
                Text(
                  'Sectores cercanos: ${flow.sectorNames.join(', ')}.',
                  style: AppText.helper,
                ),
                const SizedBox(height: AppSpace.xxs),
              ],
              Text('Fuente: modelo GEOGLOWS · estimado', style: AppText.helper),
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
