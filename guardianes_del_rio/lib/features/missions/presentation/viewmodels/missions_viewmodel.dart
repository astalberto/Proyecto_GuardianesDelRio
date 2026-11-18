import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/mission.dart';
import '../../missions_providers.dart';

/// ViewModel de Misiones ambientales: las misiones vigentes, ya ordenadas.
///
/// El avance de cada misión (`watchMissionProgress`) se agrega cuando exista
/// la sesión del usuario (F0.3), porque necesita su uid.
class MissionsViewModel extends AsyncNotifier<List<Mission>> {
  @override
  Future<List<Mission>> build() =>
      ref.watch(getActiveMissionsUseCaseProvider)();
}

final missionsViewModelProvider =
    AsyncNotifierProvider.autoDispose<MissionsViewModel, List<Mission>>(
      MissionsViewModel.new,
    );
