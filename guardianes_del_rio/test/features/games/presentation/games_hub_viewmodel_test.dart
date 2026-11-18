import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/entities/zone.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/game.dart';
import 'package:guardianes_del_rio/features/games/domain/repositories/game_repository.dart';
import 'package:guardianes_del_rio/features/games/games_providers.dart';
import 'package:guardianes_del_rio/features/games/presentation/viewmodels/games_hub_viewmodel.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fake_game_repository.dart';

class _MockGameRepository extends Mock implements GameRepository {}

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
    when(() => repository.getGames(zone: any(named: 'zone')))
        .thenAnswer((_) async => sampleGames().reversed.toList());

    final sections = await load();

    expect(sections.map((s) => s.zone), [Zone.south, Zone.north]);
    expect(sections.last.activities.map((a) => a.id), [
      'C7-true-false',
      'C7-crossword',
      'C7-match',
    ]);
  });

  test('separa lo que se juega de lo que llega pronto', () async {
    when(() => repository.getGames(zone: any(named: 'zone')))
        .thenAnswer((_) async => sampleGames());

    final south = (await load()).first;

    expect(south.playable.map((a) => a.id), ['A5-quiz']);
    expect(south.comingSoon.map((a) => a.id), ['A5-wordsearch']);
  });

  test('reúne las actividades de dos páginas de la misma zona', () async {
    GameActivity trivia(String id) => GameActivity(
      id: id,
      type: GameActivityType.quiz,
      title: id,
      config: TriviaConfig(lessonId: id),
    );
    when(() => repository.getGames(zone: any(named: 'zone'))).thenAnswer(
      (_) async => [
        Game(
          id: 'A',
          zone: Zone.south,
          title: 'A',
          activities: [trivia('A-1')],
        ),
        Game(
          id: 'B',
          zone: Zone.south,
          title: 'B',
          activities: [trivia('B-1')],
        ),
      ],
    );

    final sections = await load();

    expect(sections.single.activities.map((a) => a.id), ['A-1', 'B-1']);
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
