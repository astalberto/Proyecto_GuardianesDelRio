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
    const trivia = Game(
      id: 'trivia-zamora',
      title: 'Trivia del río Zamora',
      description: 'Responde 4 preguntas.',
      zone: Zone.north,
      config: TriviaConfig(lessonId: 'leccion-zamora-1'),
    );
    when(() => repository.getGames(zone: Zone.north))
        .thenAnswer((_) async => [trivia]);

    expect(await getGames(zone: Zone.north), [trivia]);
  });

  test('propaga el Failure del repositorio', () async {
    when(() => repository.getGames(zone: any(named: 'zone')))
        .thenAnswer((_) => Future.error(const ServerFailure()));

    await expectLater(getGames(), throwsA(isA<ServerFailure>()));
  });
}
