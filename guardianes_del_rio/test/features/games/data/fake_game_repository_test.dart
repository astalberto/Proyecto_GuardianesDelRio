import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/entities/zone.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/features/games/data/repositories/fake_game_repository.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/game.dart';

void main() {
  late FakeGameRepository repository;

  setUp(() => repository = FakeGameRepository(latency: Duration.zero));

  test('getGames filtra por zona', () async {
    final all = await repository.getGames();
    final north = await repository.getGames(zone: Zone.north);

    expect(all, hasLength(5));
    expect(north.map((g) => g.id), [
      'trivia-zamora',
      'sopa-letras-norte',
      'crucigrama-norte',
    ]);
  });

  test('getGame trae la configuración del tipo de juego', () async {
    final game = await repository.getGame('sopa-letras-sur');

    expect(game.zone, Zone.south);
    expect(
      game.config,
      isA<WordSearchConfig>().having((c) => c.words, 'words', hasLength(12)),
    );
  });

  test('un juego inexistente lanza NotFoundFailure', () async {
    await expectLater(
      repository.getGame('no-existe'),
      throwsA(isA<NotFoundFailure>()),
    );
  });

  test('Zone.fromId usa los IDs de Firestore', () {
    expect(Zone.fromId('centro'), Zone.center);
    expect(() => Zone.fromId('oeste'), throwsArgumentError);
  });
}
