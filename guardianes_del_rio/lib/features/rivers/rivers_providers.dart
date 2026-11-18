import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_providers.dart';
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

  @override
  Future<RiverDetail> build() =>
      ref.watch(getRiverDetailUseCaseProvider)(riverId);
}

final riverDetailViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<RiverDetailViewModel, RiverDetail, String>(
      RiverDetailViewModel.new,
    );

class SectorDetailViewModel extends AsyncNotifier<SectorDetail> {
  SectorDetailViewModel(this.sectorId);

  final String sectorId;

  @override
  Future<SectorDetail> build() =>
      ref.watch(getSectorDetailUseCaseProvider)(sectorId);
}

final sectorDetailViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<SectorDetailViewModel, SectorDetail, String>(
      SectorDetailViewModel.new,
    );
