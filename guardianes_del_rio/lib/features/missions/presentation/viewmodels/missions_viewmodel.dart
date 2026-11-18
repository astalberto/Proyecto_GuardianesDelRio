import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/domain/entities/player_progress.dart';
import '../../missions_providers.dart';

/// ViewModel de Misiones ambientales: las misiones vigentes, ordenadas y con
/// su avance en vivo.
class MissionsViewModel extends StreamNotifier<List<MissionStatus>> {
  @override
  Stream<List<MissionStatus>> build() =>
      ref.watch(watchMissionsUseCaseProvider)();
}

final missionsViewModelProvider =
    StreamNotifierProvider.autoDispose<MissionsViewModel, List<MissionStatus>>(
      MissionsViewModel.new,
    );
