import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/core_providers.dart';
import '../../../../core/domain/entities/sector.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/flood_alert_widgets.dart';
import '../../../../core/widgets/gdr_pressable.dart';
import '../../../../core/widgets/gdr_segmented_filters.dart';
import '../../../../core/widgets/map/river_map.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/widgets/sector_widgets.dart';
import '../../../../core/widgets/state_views.dart';
import '../viewmodels/map_viewmodel.dart';
import '../widgets/map_panel.dart';

/// Mapa de cuencas: mapa real con los ríos de Loja, hitos tocables, filtros por
/// tema y un panel inferior con la información de lo elegido.
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key, this.initialSectorId});

  /// Sector que se abre al llegar desde otra pantalla.
  final String? initialSectorId;

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  static const _collapsedHeight = 150.0;
  static const _openHeight = 372.0;

  /// En pantallas bajas el panel no tapa todo: lo elegido debe verse en el mapa.
  /// Arrastrándolo se puede abrir más.
  static const _maxPanelFraction = 0.62;

  final _map = RiverMapController();
  final _sheet = DraggableScrollableController();
  double _availableHeight = 0;

  double get _collapsedSize => _sizeFor(_collapsedHeight);
  double get _openSize => _sizeFor(_openHeight);

  double _sizeFor(double height) => _availableHeight == 0
      ? 0.4
      : math.min(height / _availableHeight, _maxPanelFraction).toDouble();

  @override
  void initState() {
    super.initState();
    _openInitialSector();
  }

  @override
  void didUpdateWidget(MapScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSectorId != widget.initialSectorId) {
      _openInitialSector();
    }
  }

  @override
  void dispose() {
    _sheet.dispose();
    super.dispose();
  }

  void _openInitialSector() {
    final id = widget.initialSectorId;
    if (id == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await ref.read(mapViewModelProvider.future);
      if (mounted) _selectSector(id);
    });
  }

  MapViewModel get _viewModel => ref.read(mapViewModelProvider.notifier);

  void _moveSheet(double size) {
    if (!_sheet.isAttached) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _sheet.jumpTo(size);
    } else {
      _sheet.animateTo(
        size,
        duration: AppMotion.standard,
        curve: AppMotion.easeOut,
      );
    }
  }

  void _selectSector(String id) {
    _viewModel.selectSector(id);
    _moveSheet(_openSize);
    _afterRebuild(() => _map.focusSpot(id));
  }

  void _selectRiver(String id) {
    _viewModel.selectRiver(id);
    _moveSheet(_openSize);
    _afterRebuild(() => _map.focusRiver(id));
  }

  /// El mapa centra por encima del panel, así que necesita recibir antes el
  /// alto del panel abierto.
  void _afterRebuild(VoidCallback focus) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) focus();
    });
  }

  void _clearSelection() {
    _viewModel.clearSelection();
    _moveSheet(_collapsedSize);
  }

  /// El filtro "Reportes" comparte la fila con los temas (ADR-0035).
  static const _reportsFilter = 'reports';

  void _setFilter(Object? filter) {
    if (filter == _reportsFilter) {
      _viewModel.showReports();
    } else {
      _viewModel.setTopic(filter as SectorTopic?);
    }
    if (ref.read(mapViewModelProvider).value?.hasSelection == false) {
      _moveSheet(_collapsedSize);
    }
  }

  @override
  Widget build(BuildContext context) {
    final map = ref.watch(mapViewModelProvider);
    return ColoredBox(
      color: AppColors.background,
      child: AsyncValueView(
        value: map,
        onRetry: () => ref.invalidate(mapViewModelProvider),
        exitLabel: 'Volver a Inicio',
        exitLocation: AppRoutes.home,
        data: _buildLoaded,
      ),
    );
  }

  Widget _buildLoaded(MapUiState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(AppSpace.screen, 12, AppSpace.screen, 4),
          child: ScreenHeader(
            overline: 'Explora tu territorio',
            title: 'Mapa de los ríos',
          ),
        ),
        // Solo con una alerta vigente; sin ella no ocupa lugar (ADR-0036).
        const ActiveFloodAlertBanner(
          padding: EdgeInsets.fromLTRB(AppSpace.screen, 0, AppSpace.screen, 8),
        ),
        GdrSegmentedFilters<Object?>(
          selected: state.reportsOnly ? _reportsFilter : state.topic,
          onSelected: _setFilter,
          options: [
            const GdrFilterOption(null, 'Todo'),
            for (final topic in SectorTopic.values)
              GdrFilterOption(topic, topic.label, icon: topicIcon(topic)),
            const GdrFilterOption(
              _reportsFilter,
              'Reportes',
              icon: AppIcons.reportDone,
            ),
          ],
        ),
        const SizedBox(height: AppSpace.xxs),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              _availableHeight = constraints.maxHeight;
              final collapsed = _collapsedSize;
              final open = math.max(_openSize, collapsed + 0.01);
              return Stack(
                children: [
                  Positioned.fill(
                    child: ref.watch(riverMapBuilderProvider)(
                      RiverMapProps(
                        scene: RiverMapScene.from(
                          state.content.rivers,
                          state.content.sectors,
                        ),
                        selectedSpotId: state.selectedSectorId,
                        selectedRiverId: state.selectedRiverId,
                        emphasizedSpotIds: state.emphasizedIds,
                        controller: _map,
                        bottomInset:
                            (state.hasSelection ? open : collapsed) *
                            constraints.maxHeight,
                        onSpotTap: _selectSector,
                        onRiverTap: _selectRiver,
                        onBackgroundTap: _clearSelection,
                      ),
                    ),
                  ),
                  Positioned(
                    top: AppSpace.md,
                    right: AppSpace.md,
                    child: _MapControls(controller: _map),
                  ),
                  DraggableScrollableSheet(
                    controller: _sheet,
                    initialChildSize: state.hasSelection ? open : collapsed,
                    minChildSize: collapsed,
                    maxChildSize: 0.94,
                    snap: true,
                    snapSizes: [open],
                    builder: (context, scrollController) => MapPanel(
                      state: state,
                      scrollController: scrollController,
                      onSelectSector: _selectSector,
                      onSelectRiver: _selectRiver,
                      onClose: _clearSelection,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _MapControls extends StatelessWidget {
  const _MapControls({required this.controller});

  final RiverMapController controller;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.brPill,
        border: AppBorders.standard,
        boxShadow: AppShadow.card,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _MapControl(
            icon: AppIcons.zoomIn,
            label: 'Acercar el mapa',
            onTap: controller.zoomIn,
          ),
          _MapControl(
            icon: AppIcons.zoomOut,
            label: 'Alejar el mapa',
            onTap: controller.zoomOut,
          ),
          _MapControl(
            icon: AppIcons.fitMap,
            label: 'Ver todos los ríos',
            onTap: controller.fitAll,
          ),
        ],
      ),
    );
  }
}

class _MapControl extends StatelessWidget {
  const _MapControl({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GdrPressable(
      onTap: onTap,
      pressedScale: 0.92,
      borderRadius: AppRadius.brPill,
      semanticLabel: label,
      child: SizedBox.square(
        dimension: 44,
        child: ExcludeSemantics(
          child: Icon(icon, size: 20, color: AppColors.navy),
        ),
      ),
    );
  }
}
