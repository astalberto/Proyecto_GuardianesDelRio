import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/core_providers.dart';
import '../../../../core/domain/entities/river_flow.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/flood_alert_widgets.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_card.dart';
import '../../../../core/widgets/gdr_chip.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/gdr_progress_bar.dart';
import '../../../../core/widgets/safety_disclaimer.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/river_eco_data.dart';
import '../viewmodels/eco_data_viewmodel.dart';
import '../viewmodels/river_flows_viewmodel.dart';
import '../widgets/river_carousel.dart';
import '../widgets/river_flow_block.dart';
import '../widgets/sensors_block.dart';

/// Sensores y calidad del agua (RF-05, patrón Detalle de datos, estándar §9):
/// el estado de los ríos, de lo urgente a lo editorial (ADR-0037, ADR-0039,
/// ADR-0040 y ADR-0041). Con una alerta vigente, o si no se sabe si la hay,
/// primero van las alertas con "Qué hacer". En un día tranquilo, primero un
/// carrusel con el caudal de cada río y el detalle del elegido, y después las
/// alertas. Al final, qué sensores hay y lo que documenta el periódico, cada
/// dato con su fuente.
class EcoDataScreen extends ConsumerStatefulWidget {
  const EcoDataScreen({super.key, this.initialRiverId});

  /// El río que se muestra primero (`?rio=` desde la ficha del río).
  final String? initialRiverId;

  @override
  ConsumerState<EcoDataScreen> createState() => _EcoDataScreenState();
}

class _EcoDataScreenState extends ConsumerState<EcoDataScreen> {
  late String? _selectedRiverId = widget.initialRiverId;

  /// Con Eco-Datos ya abierto, "Estado de este río" desde otra ficha cambia
  /// solo el `?rio=`: la pantalla es la misma y tiene que cambiar de río.
  @override
  void didUpdateWidget(EcoDataScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final riverId = widget.initialRiverId;
    if (riverId != null && riverId != oldWidget.initialRiverId) {
      _selectedRiverId = riverId;
    }
  }

  RiverEcoData _selected(List<RiverEcoData> rivers) => rivers.firstWhere(
    (item) => item.river.id == _selectedRiverId,
    orElse: () => rivers.first,
  );

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(ecoDataViewModelProvider);
    // Se escucha aquí y no en su bloque: al volver arriba, la lista suelta el
    // bloque, y al bajar otra vez se volvería a pedir el caudal.
    final flows = ref.watch(riverFlowsViewModelProvider);
    // Lo urgente primero (ADR-0041): con una alerta vigente, o si no se pudo
    // saber si la hay, las alertas van antes que los ríos. Mientras cargan no
    // se adelantan: casi siempre no hay ninguna y la pantalla saltaría.
    final alerts = ref.watch(recentFloodAlertsProvider);
    final alertsFirst =
        alerts.hasError ||
        (alerts.value?.any((alert) => alert.active) ?? false);
    final alertsSection = [
      FloodAlertsBlock(
        onManageNotices: () => context.go(AppRoutes.floodNotices),
      ),
      const SafetyDisclaimer(),
    ];
    final rivers = data.value;
    return GdrScreen(
      children: [
        const ScreenHeader(
          backLabel: 'Inicio',
          backLocation: AppRoutes.home,
          overline: 'Eco-Datos',
          title: 'Sensores y calidad del agua',
          description:
              'Cómo están los ríos hoy, las alertas de crecida y lo que '
              'documenta el periódico del taller.',
        ),
        if (alertsFirst) ...alertsSection,
        AsyncValueView(
          value: data,
          onRetry: () => ref.invalidate(ecoDataViewModelProvider),
          exitLabel: 'Volver a Inicio',
          exitLocation: AppRoutes.home,
          data: (rivers) => rivers.isEmpty
              ? const EmptyView(
                  title: 'Pronto habrá datos',
                  message: 'Estamos reuniendo la información de los ríos.',
                  actionLabel: 'Volver a Inicio',
                  actionLocation: AppRoutes.home,
                )
              : _RiversNow(
                  rivers: rivers,
                  selected: _selected(rivers),
                  flows: flows,
                  onRetryFlows: () =>
                      ref.invalidate(riverFlowsViewModelProvider),
                  onSelect: (id) {
                    setState(() => _selectedRiverId = id);
                    ref
                        .read(ecoDataViewModelProvider.notifier)
                        .viewed(
                          rivers
                              .firstWhere((item) => item.river.id == id)
                              .river,
                        );
                  },
                ),
        ),
        if (!alertsFirst) ...alertsSection,
        if (rivers != null && rivers.isNotEmpty)
          _RiverRecord(_selected(rivers)),
        const InfoBox(
          tone: InfoBoxTone.safety,
          title: 'Desde un lugar seguro',
          message:
              'Nunca te acerques al agua para medirla ni la toques. Mira el '
              'río desde un lugar seguro, sin acercarte a la orilla.',
        ),
      ],
    );
  }
}

/// Cómo está cada río ahora: el carrusel con el caudal de cada uno y los
/// tramos del elegido (ADR-0040).
class _RiversNow extends StatelessWidget {
  const _RiversNow({
    required this.rivers,
    required this.selected,
    required this.flows,
    required this.onSelect,
    required this.onRetryFlows,
  });

  final List<RiverEcoData> rivers;
  final RiverEcoData selected;
  final AsyncValue<List<ReachFlow>> flows;
  final ValueChanged<String> onSelect;
  final VoidCallback onRetryFlows;

  @override
  Widget build(BuildContext context) {
    final river = selected.river;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // El mismo nombre que la tarjeta de Inicio que trae hasta aquí.
        const SectionTitle('Los ríos hoy', count: 'Estimado'),
        Text(
          'Desliza o toca una tarjeta para ver cada río.',
          style: AppText.helper,
        ),
        const SizedBox(height: AppSpace.xs),
        RiverCarousel(
          rivers: [for (final item in rivers) item.river],
          selectedId: river.id,
          flows: flows,
          onSelect: onSelect,
        ),
        const SizedBox(height: AppSpace.block),
        RiverFlowBlock(
          flows: flows,
          riverId: river.id,
          riverName: river.name,
          onRetry: onRetryFlows,
        ),
      ],
    );
  }
}

/// Lo que se sabe del río elegido fuera del pronóstico: qué sensores hay y
/// lo que documenta el periódico.
class _RiverRecord extends StatelessWidget {
  const _RiverRecord(this.data);

  final RiverEcoData data;

  @override
  Widget build(BuildContext context) {
    final data = this.data;
    final total = data.sectorCount;
    final treatment = data.waterTreatment;
    final rainfall = data.rainfallEvent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SensorsBlock(),
        const SizedBox(height: AppSpace.block),
        const SectionTitle('Lo que documenta el periódico'),
        _StatusHero(data),
        const SizedBox(height: AppSpace.block),
        _IndexCard(
          title: 'Inundaciones',
          status: data.floodSectors > 0 ? 'Atención' : 'Sin registro',
          good: data.floodSectors == 0,
          value: '${data.floodSectors} de $total',
          unit: 'sectores',
          fraction: total == 0 ? 0 : data.floodSectors / total,
          interpretation:
              'En estos barrios, cuando llueve fuerte, el agua se sale del '
              'cauce.',
        ),
        const SizedBox(height: AppSpace.md),
        _IndexCard(
          title: 'Alcantarillado',
          status: data.sewerageSectors == total ? 'Completo' : 'Incompleto',
          good: data.sewerageSectors == total,
          value: '${data.sewerageSectors} de $total',
          unit: 'sectores con alcantarillado',
          fraction: total == 0 ? 0 : data.sewerageSectors / total,
          interpretation:
              'Donde no hay alcantarillado, las aguas sucias pueden terminar '
              'en el río.',
        ),
        if (data.landslideSectors > 0) ...[
          const SizedBox(height: AppSpace.md),
          _IndexCard(
            title: 'Deslaves',
            status: 'Atención',
            good: false,
            value: '${data.landslideSectors} de $total',
            unit: 'sectores',
            fraction: data.landslideSectors / total,
            interpretation:
                'La tierra de las laderas puede caer cerca del río cuando '
                'llueve mucho.',
          ),
        ],
        const SizedBox(height: AppSpace.md),
        _IndexCard(
          title: 'Biodiversidad',
          status: 'A cuidar',
          good: true,
          value: '${data.speciesCount}',
          unit: 'especies registradas',
          interpretation:
              'Árboles, plantas y animales que viven junto al río. Cuidarlos '
              'también protege el agua.',
        ),
        if (treatment != null) ...[
          const SizedBox(height: AppSpace.md),
          _IndexCard(
            title: 'Aguas residuales tratadas',
            status: 'Atención',
            good: false,
            value: '${treatment.value.treatedPct}',
            unit: '%',
            fraction: treatment.value.treatedPct / 100,
            interpretation:
                'Solo el ${treatment.value.treatedPct} % de las aguas usadas '
                'se limpia antes de volver al río.',
            sector: treatment,
          ),
        ],
        if (rainfall != null) ...[
          const SizedBox(height: AppSpace.md),
          _IndexCard(
            title: 'Lluvia más fuerte registrada',
            status: 'Récord',
            good: false,
            value: rainfall.value.litersPerSquareMeter.toString(),
            unit: 'l/m² en 24 h',
            interpretation:
                'Cayó el ${formatLongDate(rainfall.value.date)} e inundó el '
                'sector.',
            sector: rainfall,
          ),
        ],
        const SizedBox(height: AppSpace.block),
        GdrButton(
          label: 'Conocer el ${data.river.name}',
          arrow: true,
          onPressed: () => context.go(AppRoutes.river(data.river.id)),
        ),
        const SizedBox(height: AppSpace.md),
        const GdrFootnote(
          'Fuente: Periódico General "Alojario", Taller de proyectos urbano '
          'arquitectónicos II (enero 2026). Dato editorial, no medición. El '
          'estado es "Necesita cuidado" cuando la mitad o más de los sectores '
          'del río documentan contaminación.',
        ),
      ],
    );
  }
}

class _StatusHero extends StatelessWidget {
  const _StatusHero(this.data);

  final RiverEcoData data;

  @override
  Widget build(BuildContext context) {
    final total = data.sectorCount;
    return GdrCard.hero(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpace.xs,
            runSpacing: AppSpace.xs,
            children: [
              const GdrChip(
                'Dato editorial',
                variant: GdrChipVariant.onDark,
                icon: AppIcons.book,
              ),
              GdrChip(
                'Estado: ${data.status.label}',
                variant: GdrChipVariant.onDark,
                icon: data.status == EcoStatus.stable
                    ? AppIcons.checkCircle
                    : AppIcons.warning,
              ),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          Semantics(
            header: true,
            child: Text(
              data.river.name,
              style: AppText.titleFeature.copyWith(color: AppColors.onDark),
            ),
          ),
          const SizedBox(height: AppSpace.xxs),
          Semantics(
            label:
                '${data.pollutionSectors} de $total sectores documentan '
                'contaminación',
            // Valor y unidad en dos bloques (§4.3): si la unidad no cabe al
            // lado del número, baja entera en vez de partirse bajo él.
            child: ExcludeSemantics(
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: AppSpace.xs,
                children: [
                  Text(
                    '${data.pollutionSectors} de $total',
                    style: AppText.display.copyWith(color: AppColors.lime),
                  ),
                  Padding(
                    // Lleva la unidad a la línea base del número.
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      'sectores documentan contaminación',
                      style: AppText.unit.copyWith(
                        color: AppColors.onDarkMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpace.md),
          InfoBox(
            tone: InfoBoxTone.onDark,
            title: 'Tú puedes ayudar',
            message: data.river.careTip,
          ),
        ],
      ),
    );
  }
}

/// Tarjeta de índice (§9, Detalle de datos): título y estado en texto, la
/// fuente, el valor con su unidad, una barra y qué significa.
class _IndexCard extends StatelessWidget {
  const _IndexCard({
    required this.title,
    required this.status,
    required this.good,
    required this.value,
    required this.unit,
    required this.interpretation,
    this.fraction,
    this.sector,
  });

  final String title;
  final String status;
  final bool good;
  final String value;
  final String unit;
  final String interpretation;
  final double? fraction;

  /// El sector donde se registró el dato, con el enlace a su ficha.
  final SectorFact<Object>? sector;

  @override
  Widget build(BuildContext context) {
    final fraction = this.fraction;
    final sector = this.sector;
    return GdrCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(title, style: AppText.titleTile),
                ),
              ),
              const SizedBox(width: AppSpace.xs),
              GdrChip(
                status,
                variant: good ? GdrChipVariant.success : GdrChipVariant.warning,
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            'Fuente: periódico del taller · editorial',
            style: AppText.helper,
          ),
          const SizedBox(height: AppSpace.sm),
          Text.rich(
            TextSpan(
              text: value,
              style: AppText.titleFeature,
              children: [
                TextSpan(
                  text: ' $unit',
                  style: AppText.unit.copyWith(color: AppColors.teal),
                ),
              ],
            ),
          ),
          if (fraction != null) ...[
            const SizedBox(height: AppSpace.xs),
            GdrProgressBar(value: fraction, semanticLabel: '$value $unit'),
          ],
          const SizedBox(height: AppSpace.sm),
          Text(
            interpretation,
            style: AppText.body.copyWith(color: AppColors.textBody),
          ),
          if (sector != null)
            GdrTextLink(
              label: 'Ver el sector ${sector.sectorName}',
              arrow: true,
              onPressed: () => context.go(AppRoutes.sector(sector.sectorId)),
            ),
        ],
      ),
    );
  }
}
