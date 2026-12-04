import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_providers.dart';
import 'data/datasources/best_score_local_source.dart';
import 'data/repositories/best_score_repository_impl.dart';
import 'data/repositories/game_repository_impl.dart';
import 'domain/repositories/best_score_repository.dart';
import 'domain/repositories/game_repository.dart';
import 'domain/usecases/best_score_usecases.dart';
import 'domain/usecases/game_activity_usecases.dart';
import 'domain/usecases/get_games_usecase.dart';

// Composición de dependencias de games (ADR-0012). Los juegos salen del
// contenido (empaquetado o Firestore, ADR-0021) y `game_completed` va por el
// `ProgressEventRepository` de core (simulado o `POST /events`, ADR-0020). El
// récord del Limpiador se guarda en el teléfono (ADR-0028). En tests se
// sobreescriben los repositorios.
//
// Los juegos se descartan al salir de los Retos (autoDispose): al volver se
// leen otra vez, y un juego que el admin deshabilitó deja de ofrecerse sin
// reiniciar la app (ADR-0029).

final gameRepositoryProvider = Provider.autoDispose<GameRepository>(
  (ref) => GameRepositoryImpl(ref.watch(contentSourceProvider)),
);

final getGamesUseCaseProvider = Provider.autoDispose<GetGamesUseCase>(
  (ref) => GetGamesUseCase(ref.watch(gameRepositoryProvider)),
);

final getGameActivityUseCaseProvider =
    Provider.autoDispose<GetGameActivityUseCase>(
      (ref) => GetGameActivityUseCase(ref.watch(gameRepositoryProvider)),
    );

final completeGameActivityUseCaseProvider =
    Provider<CompleteGameActivityUseCase>(
      (ref) => CompleteGameActivityUseCase(
        ref.watch(progressEventRepositoryProvider),
        ref.watch(sessionRepositoryProvider),
      ),
    );

final bestScoreRepositoryProvider = Provider<BestScoreRepository>(
  (ref) => BestScoreRepositoryImpl(
    BestScoreLocalSource(ref.watch(sharedPreferencesProvider)),
    ref.watch(sessionRepositoryProvider),
  ),
);

final getBestScoreUseCaseProvider = Provider<GetBestScoreUseCase>(
  (ref) => GetBestScoreUseCase(ref.watch(bestScoreRepositoryProvider)),
);

final recordScoreUseCaseProvider = Provider<RecordScoreUseCase>(
  (ref) => RecordScoreUseCase(ref.watch(bestScoreRepositoryProvider)),
);
