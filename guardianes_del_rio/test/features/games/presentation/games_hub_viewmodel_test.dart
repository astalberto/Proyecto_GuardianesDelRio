import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/entities/zone.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/game.dart';
import 'package:guardianes_del_rio/features/games/domain/repositories/game_repository.dart';
import 'package:guardianes_del_rio/features/games/games_providers.dart';
import 'package:guardianes_del_rio/features/games/presentation/viewmodels/games_hub_viewmodel.dart';
import 'package:mocktail/mocktail.dart';

class _MockGameRepository extends Mock implements GameRepository {}

Game _game(String id, Zone? zone) => Game(
  id: id,
  title: id,
  description: '',
  zone: zone,
  config: TriviaConfig(lessonId: id),
);

void main() {
  late _MockGameRepository repository;
  late ProviderContainer container;

  setUp(() {
    repository = _MockGameRepository();
    container = ProviderContainer.test(
      overrides: [gameRepositoryProvider.overrideWithValue(repository)],
      retry: (_, _) => null,
    );
  });

  /// Escucha (para que el provider autoDispose siga vivo) y espera el
  /// resultado. Se llama después de preparar el mock.
  Future<List<GameSection>> load() {
    container.listen(gamesHubViewModelProvider, (_, _) {});
    return container.read(gamesHubViewModelProvider.future);
  }

  test('agrupa por zona en el orden del río, sin secciones vacías', () async {
    when(() => repository.getGames(zone: any(named: 'zone'))).thenAnswer(
      (_) async => [
        _game('norte-1', Zone.north),
        _game('libre', null),
        _game('sur-1', Zone.south),
        _game('norte-2', Zone.north),
      ],
    );

    final sections = await load();

    expect(sections.map((s) => s.zone), [Zone.south, Zone.north, null]);
    expect(sections[1].games.map((g) => g.id), ['norte-1', 'norte-2']);
  });

  test('expone el error del repositorio como AsyncError', () async {
    when(() => repository.getGames(zone: any(named: 'zone')))
        .thenAnswer((_) => Future.error(const NetworkFailure()));

    await expectLater(load(), throwsA(isA<NetworkFailure>()));
    expect(
      container.read(gamesHubViewModelProvider),
      isA<AsyncError<List<GameSection>>>(),
    );
  });
}
