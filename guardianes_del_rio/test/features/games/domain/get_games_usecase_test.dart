import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/entities/zone.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/game.dart';
import 'package:guardianes_del_rio/features/games/domain/repositories/game_repository.dart';
import 'package:guardianes_del_rio/features/games/domain/usecases/get_games_usecase.dart';
import 'package:mocktail/mocktail.dart';

class _MockGameRepository extends Mock implements GameRepository {}

void main() {
  late _MockGameRepository repository;
  late GetGamesUseCase getGames;

  setUp(() {
    repository = _MockGameRepository();
    getGames = GetGamesUseCase(repository);
  });

  test('devuelve los juegos de la zona pedida', () async {
    final page = Game(
      id: 'C7',
      zone: Zone.north,
      title: 'El río Zamora',
      activities: const [
        GameActivity(
          id: 'C7-true-false',
          type: GameActivityType.trueFalse,
          title: 'Trivia del río Zamora',
          config: TriviaConfig(lessonId: 'leccion-zamora-1'),
        ),
      ],
    );
    when(() => repository.getGames(zone: Zone.north))
        .thenAnswer((_) async => [page]);

    expect(await getGames(zone: Zone.north), [page]);
  });

  test('propaga el Failure del repositorio', () async {
    when(() => repository.getGames(zone: any(named: 'zone')))
        .thenAnswer((_) => Future.error(const ServerFailure()));

    await expectLater(getGames(), throwsA(isA<ServerFailure>()));
  });
}
