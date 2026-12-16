import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_providers.dart';
import 'domain/usecases/get_eco_data_usecase.dart';
import 'domain/usecases/watch_river_flows_usecase.dart';
import 'domain/usecases/watch_rivers_today_usecase.dart';

// Composición de dependencias de water_quality (ADR-0012). Sin proveedor de
// calidad del agua (D5), los indicadores salen del contenido del periódico. El
// caudal estimado viene de `riverFlowRepositoryProvider`, en `core/`, porque
// en el modo local también lo usan las alertas (ADR-0040).

final getEcoDataUseCaseProvider = Provider<GetEcoDataUseCase>(
  (ref) => GetEcoDataUseCase(ref.watch(riverRepositoryProvider)),
);

final watchRiverFlowsUseCaseProvider = Provider<WatchRiverFlowsUseCase>(
  (ref) => WatchRiverFlowsUseCase(
    ref.watch(riverFlowRepositoryProvider),
    ref.watch(riverRepositoryProvider),
  ),
);

final watchRiversTodayUseCaseProvider = Provider<WatchRiversTodayUseCase>(
  (ref) => WatchRiversTodayUseCase(
    ref.watch(riverRepositoryProvider),
    ref.watch(watchRiverFlowsUseCaseProvider),
  ),
);
