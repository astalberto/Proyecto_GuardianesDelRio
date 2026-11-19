import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_providers.dart';
import 'data/repositories/game_repository_impl.dart';
import 'domain/repositories/game_repository.dart';
import 'domain/usecases/get_games_usecase.dart';

// Composición de dependencias de games (ADR-0012). Los juegos salen del
// contenido (empaquetado o Firestore, ADR-0021); en tests se sobreescribe el
// repositorio.

final gameRepositoryProvider = Provider<GameRepository>(
  (ref) => GameRepositoryImpl(ref.watch(contentSourceProvider)),
);

final getGamesUseCaseProvider = Provider<GetGamesUseCase>(
  (ref) => GetGamesUseCase(ref.watch(gameRepositoryProvider)),
);
