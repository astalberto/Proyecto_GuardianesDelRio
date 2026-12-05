import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/core_providers.dart';
import '../../../../core/domain/entities/river.dart';
import '../../../../core/domain/entities/sector.dart';
import '../../domain/map_content.dart';
import '../../map_providers.dart';

/// Estado del mapa: contenido, filtro y elemento elegido.
final class MapUiState {
  const MapUiState({
    required this.content,
    this.topic,
    this.reportsOnly = false,
    this.selectedSectorId,
    this.selectedRiverId,
    this.alertSectorIds = const {},
  });

  final MapContent content;

  /// Los sectores que cubre una alerta de crecida vigente (ADR-0036). Llegan
  /// en vivo y aparte del contenido: el mapa no espera por ellos.
  final Set<String> alertSectorIds;
  final SectorTopic? topic;

  /// El filtro "Reportes": resalta los sectores con reportes aprobados
  /// (ADR-0035). Excluye a [topic].
  final bool reportsOnly;
  final String? selectedSectorId;
  final String? selectedRiverId;

  Sector? get selectedSector => switch (selectedSectorId) {
    final id? => content.sectorById(id),
    null => null,
  };

  River? get selectedRiver => switch (selectedRiverId) {
    final id? => content.riverById(id),
    null => null,
  };

  bool get hasSelection => selectedSectorId != null || selectedRiverId != null;

  /// Con el filtro "Inundación" y una alerta de crecida vigente, se
  /// resaltan los sectores que cubre la alerta (ADR-0036).
  bool get showsFloodAlert =>
      topic == SectorTopic.flood && alertSectorIds.isNotEmpty;

  /// Sectores que deja ver el filtro actual.
  List<Sector> get visibleSectors => reportsOnly
      ? content.sectorsWithReports
      : showsFloodAlert
      ? content.sectorsIn(alertSectorIds)
      : content.sectorsFor(topic);

  MapUiState _withAlerts(Set<String> ids) => MapUiState(
    content: content,
    topic: topic,
    reportsOnly: reportsOnly,
    selectedSectorId: selectedSectorId,
    selectedRiverId: selectedRiverId,
    alertSectorIds: ids,
  );

  /// Hitos resaltados por el filtro; `null` si no hay filtro.
  Set<String>? get emphasizedIds => topic == null && !reportsOnly
      ? null
      : {for (final s in visibleSectors) s.id};
}

/// ViewModel del mapa. Conserva la selección al cambiar de pestaña.
class MapViewModel extends AsyncNotifier<MapUiState> {
  @override
  Future<MapUiState> build() async {
    ref.listen(
      activeFloodSectorIdsProvider,
      (_, ids) => _update((current) => current._withAlerts(ids)),
    );
    final content = await ref.watch(getMapContentUseCaseProvider)();
    return MapUiState(
      content: content,
      alertSectorIds: ref.read(activeFloodSectorIdsProvider),
    );
  }

  void _update(MapUiState Function(MapUiState current) change) {
    final current = state.value;
    if (current != null) state = AsyncData(change(current));
  }

  void selectSector(String sectorId) => _update(
    (current) => MapUiState(
      content: current.content,
      alertSectorIds: current.alertSectorIds,
      topic: current.topic,
      reportsOnly: current.reportsOnly,
      selectedSectorId: sectorId,
    ),
  );

  void selectRiver(String riverId) => _update(
    (current) => MapUiState(
      content: current.content,
      alertSectorIds: current.alertSectorIds,
      topic: current.topic,
      reportsOnly: current.reportsOnly,
      selectedRiverId: riverId,
    ),
  );

  void clearSelection() => _update(
    (current) => MapUiState(
      content: current.content,
      alertSectorIds: current.alertSectorIds,
      topic: current.topic,
      reportsOnly: current.reportsOnly,
    ),
  );

  /// El filtro "Reportes" (ADR-0035). Si el sector elegido no tiene reportes,
  /// se deselecciona.
  void showReports() => _update((current) {
    final sector = current.selectedSector;
    final keepsSector =
        sector != null && current.content.reportsOf(sector.id).isNotEmpty;
    return MapUiState(
      content: current.content,
      alertSectorIds: current.alertSectorIds,
      reportsOnly: true,
      selectedSectorId: keepsSector ? sector.id : null,
      selectedRiverId: current.selectedRiverId,
    );
  });

  /// Si el sector elegido no pertenece al nuevo filtro, se deselecciona.
  void setTopic(SectorTopic? topic) => _update((current) {
    final sector = current.selectedSector;
    final keepsSector =
        sector != null && (topic == null || sector.topics.contains(topic));
    return MapUiState(
      content: current.content,
      alertSectorIds: current.alertSectorIds,
      topic: topic,
      selectedSectorId: keepsSector ? sector.id : null,
      selectedRiverId: current.selectedRiverId,
    );
  });
}

final mapViewModelProvider = AsyncNotifierProvider<MapViewModel, MapUiState>(
  MapViewModel.new,
);
