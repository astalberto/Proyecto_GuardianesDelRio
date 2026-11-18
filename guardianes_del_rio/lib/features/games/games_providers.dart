import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/repositories/fake_game_repository.dart';
import 'domain/repositories/game_repository.dart';
import 'domain/usecases/get_games_usecase.dart';

// Composición de dependencias de games (ARCHITECTURE.md §2.3). Fake hasta que
// exista FirebaseGameDataSource; en tests se sobreescribe el repositorio.

final gameRepositoryProvider = Provider<GameRepository>(
  (ref) => FakeGameRepository(),
);

final getGamesUseCaseProvider = Provider<GetGamesUseCase>(
  (ref) => GetGamesUseCase(ref.watch(gameRepositoryProvider)),
);
