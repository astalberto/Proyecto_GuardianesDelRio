import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/core_providers.dart';
import '../../../../core/domain/entities/river.dart';
import '../../../../core/domain/events/progress_event.dart';
import '../../domain/entities/river_eco_data.dart';
import '../../water_quality_providers.dart';

class EcoDataViewModel extends AsyncNotifier<List<RiverEcoData>> {
  @override
  Future<List<RiverEcoData>> build() async {
    final rivers = await ref.watch(getEcoDataUseCaseProvider)();
    // La pantalla abre con el primer río a la vista.
    if (rivers.isNotEmpty) viewed(rivers.first.river);
    return rivers;
  }

  /// El Eco-Datos de [river] quedó a la vista: registra su primera consulta si
  /// da Gotas XP (`content_viewed`, ADR-0027). Si falla, no interrumpe.
  void viewed(River river) => ref
      .read(recordContentViewUseCaseProvider)(
        contentId: river.ecoContentId,
        type: ViewedContentType.ecoReport,
        highPriority: river.ecoHighPriority,
      )
      .ignore();
}

final ecoDataViewModelProvider =
    AsyncNotifierProvider.autoDispose<EcoDataViewModel, List<RiverEcoData>>(
      EcoDataViewModel.new,
    );
