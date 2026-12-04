import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  });

  final MapContent content;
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

  /// Sectores que deja ver el filtro actual.
  List<Sector> get visibleSectors =>
      reportsOnly ? content.sectorsWithReports : content.sectorsFor(topic);

  /// Hitos resaltados por el filtro; `null` si no hay filtro.
  Set<String>? get emphasizedIds => topic == null && !reportsOnly
      ? null
      : {for (final s in visibleSectors) s.id};
}

/// ViewModel del mapa. Conserva la selección al cambiar de pestaña.
class MapViewModel extends AsyncNotifier<MapUiState> {
  @override
  Future<MapUiState> build() async =>
      MapUiState(content: await ref.watch(getMapContentUseCaseProvider)());

  void _update(MapUiState Function(MapUiState current) change) {
    final current = state.value;
    if (current != null) state = AsyncData(change(current));
  }

  void selectSector(String sectorId) => _update(
    (current) => MapUiState(
      content: current.content,
      topic: current.topic,
      reportsOnly: current.reportsOnly,
      selectedSectorId: sectorId,
    ),
  );

  void selectRiver(String riverId) => _update(
    (current) => MapUiState(
      content: current.content,
      topic: current.topic,
      reportsOnly: current.reportsOnly,
      selectedRiverId: riverId,
    ),
  );

  void clearSelection() => _update(
    (current) => MapUiState(
      content: current.content,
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
      topic: topic,
      selectedSectorId: keepsSector ? sector.id : null,
      selectedRiverId: current.selectedRiverId,
    );
  });
}

final mapViewModelProvider = AsyncNotifierProvider<MapViewModel, MapUiState>(
  MapViewModel.new,
);
