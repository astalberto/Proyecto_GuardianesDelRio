import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/river_eco_data.dart';
import '../../water_quality_providers.dart';

class EcoDataViewModel extends AsyncNotifier<List<RiverEcoData>> {
  @override
  Future<List<RiverEcoData>> build() => ref.watch(getEcoDataUseCaseProvider)();
}

final ecoDataViewModelProvider =
    AsyncNotifierProvider.autoDispose<EcoDataViewModel, List<RiverEcoData>>(
      EcoDataViewModel.new,
    );
