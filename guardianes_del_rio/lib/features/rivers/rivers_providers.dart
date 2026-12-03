import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_providers.dart';
import '../../core/domain/events/progress_event.dart';
import 'domain/river_details.dart';

final getRiverDetailUseCaseProvider = Provider<GetRiverDetailUseCase>(
  (ref) => GetRiverDetailUseCase(ref.watch(riverRepositoryProvider)),
);

final getSectorDetailUseCaseProvider = Provider<GetSectorDetailUseCase>(
  (ref) => GetSectorDetailUseCase(ref.watch(riverRepositoryProvider)),
);

class RiverDetailViewModel extends AsyncNotifier<RiverDetail> {
  RiverDetailViewModel(this.riverId);

  final String riverId;

  /// Al cargar la ficha registra su primera consulta si da Gotas XP
  /// (`content_viewed`, ADR-0027); si falla, la ficha se muestra igual.
  @override
  Future<RiverDetail> build() async {
    final detail = await ref.watch(getRiverDetailUseCaseProvider)(riverId);
    ref
        .read(recordContentViewUseCaseProvider)(
          contentId: detail.river.id,
          type: ViewedContentType.riverStory,
          highPriority: detail.river.highPriority,
        )
        .ignore();
    return detail;
  }
}

final riverDetailViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<RiverDetailViewModel, RiverDetail, String>(
      RiverDetailViewModel.new,
    );

class SectorDetailViewModel extends AsyncNotifier<SectorDetail> {
  SectorDetailViewModel(this.sectorId);

  final String sectorId;

  /// Como la ficha del río: la historia del sector cuenta como `river_story`.
  @override
  Future<SectorDetail> build() async {
    final detail = await ref.watch(getSectorDetailUseCaseProvider)(sectorId);
    ref
        .read(recordContentViewUseCaseProvider)(
          contentId: detail.sector.id,
          type: ViewedContentType.riverStory,
          highPriority: detail.sector.highPriority,
        )
        .ignore();
    return detail;
  }
}

final sectorDetailViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<SectorDetailViewModel, SectorDetail, String>(
      SectorDetailViewModel.new,
    );
