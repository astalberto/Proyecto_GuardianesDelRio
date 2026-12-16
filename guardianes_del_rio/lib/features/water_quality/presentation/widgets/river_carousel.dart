import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/domain/entities/flood_alert.dart';
import '../../../../core/domain/entities/river.dart';
import '../../../../core/domain/entities/river_flow.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/flood_alert_widgets.dart';
import '../../../../core/widgets/gdr_chip.dart';
import '../../../../core/widgets/gdr_pressable.dart';
import '../../domain/entities/river_flow_overview.dart';

/// Un río por tarjeta, con su foto, el caudal estimado de ahora y qué tan
/// peligroso está (enmienda E-09, ADR-0040). Deslizar o tocar una tarjeta
/// elige el río que se muestra abajo.
///
/// La foto va oscurecida con `navyDeep` al 72 %, sin degradado (§3.4): así el
/// texto blanco da 5.8:1 y el valor en lima 4.5:1 aun sobre un cielo blanco.
/// El crédito va debajo, nunca encima (E-06).
class RiverCarousel extends StatefulWidget {
  const RiverCarousel({
    super.key,
    required this.rivers,
    required this.selectedId,
    required this.flows,
    required this.onSelect,
  });

  final List<River> rivers;
  final String selectedId;

  /// Los tramos de todos los ríos.
  final AsyncValue<List<ReachFlow>> flows;
  final ValueChanged<String> onSelect;

  @override
  State<RiverCarousel> createState() => _RiverCarouselState();
}

class _RiverCarouselState extends State<RiverCarousel> {
  /// Cuánto ocupa la tarjeta del centro: las de los lados asoman.
  static const _viewport = 0.8;

  /// La capa sobre la foto (ver la clase).
  static const _shade = 0.72;

  late final PageController _pages = PageController(
    viewportFraction: _viewport,
    initialPage: _indexOf(widget.selectedId),
  );

  int _indexOf(String id) {
    final index = widget.rivers.indexWhere((river) => river.id == id);
    return index < 0 ? 0 : index;
  }

  /// Con Eco-Datos abierto, "Estado de este río" desde otra ficha cambia el
  /// río elegido: el carrusel lo sigue.
  @override
  void didUpdateWidget(RiverCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final index = _indexOf(widget.selectedId);
    if (_pages.hasClients && _pages.page?.round() != index) {
      _goTo(index);
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _goTo(int index) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(index);
    } else {
      _pages.animateToPage(
        index,
        duration: AppMotion.standard,
        curve: AppMotion.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = _indexOf(widget.selectedId);
    final photo = widget.rivers[selected].photos.firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) => Stack(
            children: [
              // Un PageView necesita una altura fija y el texto crece con el
              // del sistema: se miden, sin mostrarlas, las tarjetas con el
              // mismo ancho, y el carrusel toma la más alta. Así nada se corta
              // con el texto grande ni con otra fuente.
              Visibility(
                visible: false,
                maintainSize: true,
                maintainAnimation: true,
                maintainState: true,
                child: Center(
                  child: SizedBox(
                    width:
                        constraints.maxWidth * _viewport - 2 * _RiverCard.gap,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: _RiverCard.minHeight,
                      ),
                      child: Stack(
                        children: [
                          for (final river in widget.rivers)
                            _CardContent.of(river, widget.flows),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: PageView(
                  controller: _pages,
                  // El lector de pantalla también llega a las de los lados.
                  allowImplicitScrolling: true,
                  onPageChanged: (index) {
                    final id = widget.rivers[index].id;
                    if (id != widget.selectedId) widget.onSelect(id);
                  },
                  children: [
                    for (final (index, river) in widget.rivers.indexed)
                      _RiverCard(
                        river: river,
                        flows: widget.flows,
                        selected: index == selected,
                        shade: _shade,
                        onTap: () {
                          if (index != selected) _goTo(index);
                        },
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.xs),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                photo?.credit ?? 'Sin foto de este río todavía.',
                style: AppText.helper,
              ),
            ),
            const SizedBox(width: AppSpace.xs),
            GdrChip(
              '${selected + 1} de ${widget.rivers.length}',
              semanticLabel: 'Río ${selected + 1} de ${widget.rivers.length}',
            ),
          ],
        ),
      ],
    );
  }
}

class _RiverCard extends StatelessWidget {
  const _RiverCard({
    required this.river,
    required this.flows,
    required this.selected,
    required this.shade,
    required this.onTap,
  });

  /// El aire entre una tarjeta y la de al lado, a cada lado.
  static const gap = AppSpace.xxs;

  /// Lo más bajo que queda una tarjeta: vertical, como las de HydroMet.
  static const minHeight = 240.0;

  final River river;
  final AsyncValue<List<ReachFlow>> flows;
  final bool selected;
  final double shade;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion ? Duration.zero : AppMotion.standard;
    final content = _CardContent.of(river, flows);
    final photo = river.photos.firstOrNull;
    return AnimatedScale(
      scale: selected ? 1 : 0.9,
      duration: duration,
      curve: AppMotion.easeOut,
      child: AnimatedOpacity(
        opacity: selected ? 1 : 0.6,
        duration: duration,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: gap),
          child: GdrPressable(
            onTap: onTap,
            selected: selected,
            semanticLabel: content.semantics,
            child: ClipRRect(
              borderRadius: AppRadius.brXl,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (photo != null)
                    Image.asset(
                      photo.asset,
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                      // Si no carga, queda el fondo navy de abajo.
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ColoredBox(
                    color: photo == null
                        ? AppColors.navy
                        : AppColors.navyDeep.withValues(alpha: shade),
                  ),
                  ExcludeSemantics(child: Center(child: content)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Lo que dice una tarjeta. El carrusel también lo usa, sin mostrarlo, para
/// medir su altura.
class _CardContent extends StatelessWidget {
  const _CardContent({
    required this.name,
    required this.value,
    required this.caption,
    required this.level,
    required this.hasFlow,
  });

  factory _CardContent.of(River river, AsyncValue<List<ReachFlow>> flows) {
    final overview = switch (flows) {
      AsyncData(:final value) => RiverFlowOverview.of(river.id, value),
      _ => null,
    };
    final (value, caption) = switch ((flows, overview)) {
      (_, final RiverFlowOverview overview) => (
        formatFlow(overview.lead.current.flow),
        'caudal estimado ahora',
      ),
      (AsyncLoading(), _) => (null, 'Calculando el caudal…'),
      _ => (null, 'Sin caudal por ahora'),
    };
    return _CardContent(
      name: river.name,
      value: value,
      caption: caption,
      level: overview?.level,
      hasFlow: overview != null,
    );
  }

  final String name;
  final String? value;
  final String caption;
  final FloodLevel? level;
  final bool hasFlow;

  /// Lo mismo, en una frase para el lector de pantalla.
  String get semantics {
    final flow = switch (value) {
      final value? =>
        'Caudal estimado ahora: $value metros cúbicos por segundo',
      null => caption,
    };
    final danger = switch (level) {
      final level? => capitalized(floodDanger(level)),
      null when hasFlow => 'Sin crecida prevista',
      null => null,
    };
    return [name, flow, ?danger].join('. ');
  }

  @override
  Widget build(BuildContext context) {
    final value = this.value;
    final level = this.level;
    return Padding(
      padding: const EdgeInsets.all(AppSpace.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(AppIcons.waves, size: 32, color: AppColors.onDark),
          const SizedBox(height: AppSpace.xs),
          Text(
            name,
            textAlign: TextAlign.center,
            style: AppText.titleCard.copyWith(color: AppColors.onDark),
          ),
          const SizedBox(height: AppSpace.xs),
          if (value != null)
            // Valor y unidad en dos estilos (§4.3).
            Text.rich(
              TextSpan(
                text: value,
                style: AppText.hero.copyWith(color: AppColors.lime),
                children: [
                  TextSpan(
                    text: ' m³/s',
                    style: AppText.unit.copyWith(color: AppColors.onDark),
                  ),
                ],
              ),
              textAlign: TextAlign.center,
            ),
          Text(
            caption,
            textAlign: TextAlign.center,
            style: AppText.body.copyWith(color: AppColors.onDark),
          ),
          if (hasFlow) ...[
            const SizedBox(height: AppSpace.sm),
            // En la tarjeta, solo qué tan peligroso está; el nombre del nivel
            // va abajo, en la escala del río elegido.
            switch (level) {
              final level? => GdrChip(
                capitalized(floodDanger(level)),
                variant: level == FloodLevel.warning
                    ? GdrChipVariant.warning
                    : GdrChipVariant.info,
                icon: AppIcons.warning,
              ),
              // Sin verde: que el modelo no vea una crecida no quiere decir que
              // el río sea seguro (E-09).
              null => const GdrChip('Sin crecida prevista'),
            },
          ],
        ],
      ),
    );
  }
}
