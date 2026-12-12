import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_providers.dart';
import '../../core/data/firebase/firebase_providers.dart';
import 'data/datasources/geoglows_datasource.dart';
import 'data/datasources/river_flow_firestore_datasource.dart';
import 'data/repositories/firestore_river_flow_repository.dart';
import 'data/repositories/geoglows_river_flow_repository.dart';
import 'domain/repositories/river_flow_repository.dart';
import 'domain/usecases/get_eco_data_usecase.dart';
import 'domain/usecases/watch_river_flows_usecase.dart';

// Composición de dependencias de water_quality (ADR-0012). Sin proveedor de
// calidad del agua (D5), los indicadores salen del contenido del periódico.

final getEcoDataUseCaseProvider = Provider<GetEcoDataUseCase>(
  (ref) => GetEcoDataUseCase(ref.watch(riverRepositoryProvider)),
);

/// El caudal estimado (ADR-0039). En el modo servidor lo guarda el backend en
/// Firestore; en el modo local, sin backend, la app se lo pide a GEOGLOWS. En
/// tests se sobreescribe.
final riverFlowRepositoryProvider = Provider<RiverFlowRepository>((ref) {
  if (ref.watch(serverProgressProvider)) {
    return FirestoreRiverFlowRepository(
      RiverFlowFirestoreDataSource(ref.watch(firestoreProvider)),
    );
  }
  final geoglows = GeoglowsDataSource();
  ref.onDispose(geoglows.close);
  return GeoglowsRiverFlowRepository(
    geoglows,
    ref.watch(contentAssetsProvider),
  );
});

final watchRiverFlowsUseCaseProvider = Provider<WatchRiverFlowsUseCase>(
  (ref) => WatchRiverFlowsUseCase(
    ref.watch(riverFlowRepositoryProvider),
    ref.watch(riverRepositoryProvider),
  ),
);
