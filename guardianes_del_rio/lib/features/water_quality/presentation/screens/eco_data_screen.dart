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
import '../../../../core/widgets/gdr_pressable.dart';
import '../../../../core/widgets/gdr_segmented_filters.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/river_eco_data.dart';
import '../viewmodels/eco_data_viewmodel.dart';
import '../viewmodels/river_flows_viewmodel.dart';
import '../widgets/river_carousel.dart';
import '../widgets/river_flow_block.dart';
import '../widgets/sensors_block.dart';

/// Lo que se ve de un río, una cosa a la vez (E-13).
enum _Tab {
  flow('Caudal', AppIcons.waves),
  alerts('Alertas', AppIcons.warning),
  record('Periódico', AppIcons.book);

  const _Tab(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// Cómo están los ríos (RF-05, patrón Detalle de datos, estándar §9; ADR-0037
/// y ADR-0039 a ADR-0042). Se elige un río en el carrusel y, en pestañas, qué
/// ver de él: su caudal, sus alertas o lo que documenta el periódico (E-13).
/// Así la pantalla muestra una cosa a la vez en vez de todo seguido. Con una
/// alerta vigente, o si no se sabe si la hay, las alertas van arriba de todo,
/// con qué hacer y el 911. Si no, qué hacer y el 911 van al final, debajo de
/// las pestañas, y se ven con cualquiera de ellas (principio 4).
class EcoDataScreen extends ConsumerStatefulWidget {
  const EcoDataScreen({super.key, this.initialRiverId});

  /// El río que se muestra primero (`?rio=` desde la ficha del río).
  final String? initialRiverId;

  @override
  ConsumerState<EcoDataScreen> createState() => _EcoDataScreenState();
}

class _EcoDataScreenState extends ConsumerState<EcoDataScreen> {
  late String? _selectedRiverId = widget.initialRiverId;

  /// Se mantiene al cambiar de río: así se comparan.
  var _tab = _Tab.flow;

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
    void manageNotices() => context.go(AppRoutes.floodNotices);
    // Con las alertas arriba, su pestaña sobra.
    final tabs = [
      for (final tab in _Tab.values)
        if (!alertsFirst || tab != _Tab.alerts) tab,
    ];
    final tab = tabs.contains(_tab) ? _tab : _Tab.flow;
    return GdrScreen(
      children: [
        const ScreenHeader(
          backLabel: 'Inicio',
          backLocation: AppRoutes.home,
          overline: 'Eco-Datos',
          title: 'Cómo están los ríos',
          description: 'Desliza para elegir un río y mira cómo está.',
        ),
        // Qué hacer y el 911 van una sola vez (E-12): con las alertas, si van
        // arriba, o al final.
        if (alertsFirst) FloodAlertsBlock(onManageNotices: manageNotices),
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
              : _RiverExplorer(
                  rivers: rivers,
                  selected: _selected(rivers),
                  flows: flows,
                  tabs: tabs,
                  tab: tab,
                  onTab: (tab) => setState(() => _tab = tab),
                  onManageNotices: manageNotices,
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
        if (!alertsFirst) const FloodSafetyBox(),
      ],
    );
  }
}

/// El carrusel para elegir el río y, en pestañas, qué ver de él (E-13).
class _RiverExplorer extends StatelessWidget {
  const _RiverExplorer({
    required this.rivers,
    required this.selected,
    required this.flows,
    required this.tabs,
    required this.tab,
    required this.onTab,
    required this.onSelect,
    required this.onManageNotices,
    required this.onRetryFlows,
  });

  final List<RiverEcoData> rivers;
  final RiverEcoData selected;
  final AsyncValue<List<ReachFlow>> flows;
  final List<_Tab> tabs;
  final _Tab tab;
  final ValueChanged<_Tab> onTab;
  final ValueChanged<String> onSelect;
  final VoidCallback onManageNotices;
  final VoidCallback onRetryFlows;

  @override
  Widget build(BuildContext context) {
    final river = selected.river;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RiverCarousel(
          rivers: [for (final item in rivers) item.river],
          selectedId: river.id,
          flows: flows,
          onSelect: onSelect,
        ),
        const SizedBox(height: AppSpace.lg),
        GdrSegmentedFilters<_Tab>(
          padding: EdgeInsets.zero,
          selected: tab,
          onSelected: onTab,
          options: [
            for (final tab in tabs)
              GdrFilterOption(tab, tab.label, icon: tab.icon),
          ],
        ),
        const SizedBox(height: AppSpace.md),
        switch (tab) {
          _Tab.flow => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              RiverFlowBlock(
                flows: flows,
                riverId: river.id,
                onRetry: onRetryFlows,
              ),
              // Junto al caudal estimado: quien busca una medición la
              // encuentra aquí (D5).
              const SensorsBlock(),
            ],
          ),
          _Tab.alerts => FloodAlertsBlock(
            riverId: river.id,
            inTab: true,
            onManageNotices: onManageNotices,
          ),
          // Otro río empieza con sus datos cerrados.
          _Tab.record => _RiverRecord(selected, key: ValueKey(river.id)),
        },
      ],
    );
  }
}

/// Lo que documenta el periódico del río elegido: el estado y una lista corta
/// con cada dato. Qué significa cada uno se abre tocándolo (E-13).
class _RiverRecord extends StatelessWidget {
  const _RiverRecord(this.data, {super.key});

  final RiverEcoData data;

  @override
  Widget build(BuildContext context) {
    final data = this.data;
    final total = data.sectorCount;
    final treatment = data.waterTreatment;
    final rainfall = data.rainfallEvent;
    final indexes = [
      _Index(
        title: 'Inundaciones',
        status: data.floodSectors > 0 ? 'Atención' : 'Sin registro',
        good: data.floodSectors == 0,
        value: '${data.floodSectors} de $total',
        unit: 'sectores',
        meaning:
            'En estos barrios, cuando llueve fuerte, el agua se sale del '
            'cauce.',
      ),
      _Index(
        title: 'Alcantarillado',
        status: data.sewerageSectors == total ? 'Completo' : 'Incompleto',
        good: data.sewerageSectors == total,
        value: '${data.sewerageSectors} de $total',
        unit: 'sectores con alcantarillado',
        meaning:
            'Donde no hay alcantarillado, las aguas sucias pueden terminar en '
            'el río.',
      ),
      if (data.landslideSectors > 0)
        _Index(
          title: 'Deslaves',
          status: 'Atención',
          good: false,
          value: '${data.landslideSectors} de $total',
          unit: 'sectores',
          meaning:
              'La tierra de las laderas puede caer cerca del río cuando llueve '
              'mucho.',
        ),
      _Index(
        title: 'Biodiversidad',
        status: 'A cuidar',
        good: true,
        value: '${data.speciesCount}',
        unit: 'especies registradas',
        meaning:
            'Árboles, plantas y animales que viven junto al río. Cuidarlos '
            'también protege el agua.',
      ),
      if (treatment != null)
        _Index(
          title: 'Aguas residuales tratadas',
          status: 'Atención',
          good: false,
          value: '${treatment.value.treatedPct}',
          unit: '%',
          meaning:
              'Solo el ${treatment.value.treatedPct} % de las aguas usadas se '
              'limpia antes de volver al río.',
          sector: treatment,
        ),
      if (rainfall != null)
        _Index(
          title: 'Lluvia más fuerte registrada',
          status: 'Récord',
          good: false,
          value: rainfall.value.litersPerSquareMeter.toString(),
          unit: 'l/m² en 24 h',
          meaning:
              'Cayó el ${formatLongDate(rainfall.value.date)} e inundó el '
              'sector.',
          sector: rainfall,
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _StatusHero(data),
        const SizedBox(height: AppSpace.md),
        Text('Toca un dato para ver qué significa.', style: AppText.helper),
        const SizedBox(height: AppSpace.xs),
        _IndexList(indexes),
        const SizedBox(height: AppSpace.md),
        GdrButton(
          label: 'Conocer el ${data.river.name}',
          arrow: true,
          onPressed: () => context.go(AppRoutes.river(data.river.id)),
        ),
        const SizedBox(height: AppSpace.md),
        const GdrFootnote(
          'El estado es "Necesita cuidado" cuando la mitad o más de los '
          'sectores documentan contaminación. Fuente: Periódico General '
          '"Alojario", Taller de proyectos urbano arquitectónicos II (enero '
          '2026). Dato editorial, no medición.',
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

/// Un dato del periódico: qué es, cuánto, su estado en texto y qué significa.
final class _Index {
  const _Index({
    required this.title,
    required this.status,
    required this.good,
    required this.value,
    required this.unit,
    required this.meaning,
    this.sector,
  });

  final String title;
  final String status;
  final bool good;
  final String value;
  final String unit;
  final String meaning;

  /// El sector donde se registró el dato, con el enlace a su ficha.
  final SectorFact<Object>? sector;
}

/// Los datos del periódico en una sola tarjeta, una fila por dato con la
/// línea de borde entre fila y fila (§6.2, E-12). Cada fila se abre para
/// decir qué significa (E-13).
class _IndexList extends StatelessWidget {
  const _IndexList(this.indexes);

  final List<_Index> indexes;

  @override
  Widget build(BuildContext context) => GdrCard.compact(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, index) in indexes.indexed) ...[
          if (i > 0)
            const SizedBox(
              height: 1,
              child: ColoredBox(color: AppColors.border),
            ),
          _IndexRow(index),
        ],
      ],
    ),
  );
}

/// Un dato: qué es, cuánto y su estado; al tocarlo, qué significa y, si lo
/// hay, el sector donde se registró.
class _IndexRow extends StatefulWidget {
  const _IndexRow(this.index);

  final _Index index;

  @override
  State<_IndexRow> createState() => _IndexRowState();
}

class _IndexRowState extends State<_IndexRow> {
  var _open = false;

  @override
  Widget build(BuildContext context) {
    final index = widget.index;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppMotion.standard;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          expanded: _open,
          child: GdrPressable(
            onTap: () => setState(() => _open = !_open),
            borderRadius: AppRadius.brMd,
            // Se lee en una frase: "Inundaciones: 3 de 8 sectores. Atención".
            semanticLabel:
                '${index.title}: ${index.value} ${index.unit}. '
                '${index.status}',
            child: ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(index.title, style: AppText.label),
                          const SizedBox(height: 2),
                          Text.rich(
                            TextSpan(
                              text: index.value,
                              style: AppText.label.copyWith(
                                color: AppColors.navy,
                              ),
                              children: [
                                TextSpan(
                                  text: ' ${index.unit}',
                                  style: AppText.helper,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpace.xs),
                    GdrChip(
                      index.status,
                      variant: index.good
                          ? GdrChipVariant.success
                          : GdrChipVariant.warning,
                    ),
                    const SizedBox(width: AppSpace.xs),
                    AnimatedRotation(
                      turns: _open ? 0.5 : 0,
                      duration: duration,
                      curve: AppMotion.easeOut,
                      child: const Icon(
                        AppIcons.chevronDown,
                        size: 18,
                        color: AppColors.teal,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: duration,
          curve: AppMotion.easeOut,
          alignment: Alignment.topCenter,
          child: _open
              ? Padding(
                  padding: const EdgeInsets.only(bottom: AppSpace.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        index.meaning,
                        style: AppText.body.copyWith(color: AppColors.textBody),
                      ),
                      if (index.sector case final sector?)
                        GdrTextLink(
                          label: 'Ver el sector ${sector.sectorName}',
                          arrow: true,
                          onPressed: () =>
                              context.go(AppRoutes.sector(sector.sectorId)),
                        ),
                    ],
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}
