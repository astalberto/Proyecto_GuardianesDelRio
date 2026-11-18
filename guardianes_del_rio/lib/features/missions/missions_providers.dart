import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_providers.dart';
import 'domain/usecases/watch_missions_usecase.dart';

// Composición de dependencias de missions (ADR-0012). Las misiones y su avance
// los publica el backend dentro del progreso del jugador (ADR-0015, ADR-0016):
// no hay un repositorio de misiones aparte.

final watchMissionsUseCaseProvider = Provider<WatchMissionsUseCase>(
  (ref) => WatchMissionsUseCase(
    ref.watch(progressEventRepositoryProvider),
    ref.watch(sessionRepositoryProvider),
  ),
);
