import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/repositories/fake_mission_repository.dart';
import 'domain/repositories/mission_repository.dart';
import 'domain/usecases/get_active_missions_usecase.dart';

// Composición de dependencias de missions (ARCHITECTURE.md §2.3). Fake hasta
// que exista FirebaseMissionDataSource; en tests se sobreescribe el
// repositorio.

final missionRepositoryProvider = Provider<MissionRepository>(
  (ref) => FakeMissionRepository(),
);

final getActiveMissionsUseCaseProvider = Provider<GetActiveMissionsUseCase>(
  (ref) => GetActiveMissionsUseCase(ref.watch(missionRepositoryProvider)),
);
