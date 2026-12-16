import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/domain/entities/river_flow.dart';
import '../../water_quality_providers.dart';

/// ViewModel del caudal estimado: los tramos de todos los ríos, para cambiar
/// de río en la pantalla sin volver a pedirlos (ADR-0039).
class RiverFlowsViewModel extends StreamNotifier<List<ReachFlow>> {
  @override
  Stream<List<ReachFlow>> build() =>
      ref.watch(watchRiverFlowsUseCaseProvider)();
}

final riverFlowsViewModelProvider =
    StreamNotifierProvider.autoDispose<RiverFlowsViewModel, List<ReachFlow>>(
      RiverFlowsViewModel.new,
    );
