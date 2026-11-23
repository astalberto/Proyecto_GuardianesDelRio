import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/game.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/grid_cell.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/word_search_play.dart';

import '../../../helpers/fake_game_repository.dart';

void main() {
  late WordSearchPlay play;

  setUp(() => play = WordSearchPlay.start(sampleWordSearch()));

  test('encuentra una palabra al derecho', () {
    final move = play.select(const GridCell(0, 0), const GridCell(0, 3));

    expect(move.result, WordSearchResult.found);
    expect(move.word, 'LOJA');
    expect(move.play.found['LOJA'], hasLength(4));
    expect(move.play.isComplete, isFalse);
  });

  test('también al revés, y sin contar dos veces', () {
    final first = play.select(const GridCell(3, 0), const GridCell(1, 0));
    expect(first.result, WordSearchResult.found);
    expect(first.word, 'RIO');

    final again = first.play.select(const GridCell(1, 0), const GridCell(3, 0));
    expect(again.result, WordSearchResult.alreadyFound);
    expect(again.play.found, hasLength(1));
  });

  test('una línea que no es palabra, o torcida, no cuenta', () {
    expect(
      play.select(const GridCell(1, 1), const GridCell(1, 3)).result,
      WordSearchResult.notAWord,
    );
    expect(
      play.select(const GridCell(0, 0), const GridCell(2, 1)).result,
      WordSearchResult.notAWord,
      reason: 'No es recta ni diagonal',
    );
  });

  test('termina al encontrar todas', () {
    final done = play
        .select(const GridCell(0, 0), const GridCell(0, 3))
        .play
        .select(const GridCell(1, 0), const GridCell(3, 0))
        .play;

    expect(done.isComplete, isTrue);
    expect(done.foundCells, hasLength(7));
  });

  test('las tildes no importan al comparar, pero la Ñ sí', () {
    final accents = WordSearchPlay.start(
      WordSearchConfig(words: const ['RÍO', 'AÑO'], grid: const ['RIO', 'ANO']),
    );

    expect(
      accents.select(const GridCell(0, 0), const GridCell(0, 2)).result,
      WordSearchResult.found,
    );
    expect(
      accents.select(const GridCell(1, 0), const GridCell(1, 2)).result,
      WordSearchResult.notAWord,
    );
  });

  test('el arrastre se endereza hacia la dirección más cercana', () {
    final grid = WordSearchPlay.start(
      WordSearchConfig(words: const ['A'], grid: List.filled(6, 'AAAAAA')),
    );

    expect(grid.snapLine(const GridCell(0, 0), const GridCell(1, 4)), [
      for (var column = 0; column <= 4; column++) GridCell(0, column),
    ]);
    expect(
      grid.snapLine(const GridCell(0, 0), const GridCell(3, 4)).last,
      const GridCell(4, 4),
    );
    expect(
      grid.snapLine(const GridCell(2, 2), const GridCell(9, 2)).last,
      const GridCell(5, 2),
      reason: 'Se corta en el borde',
    );
  });

  test('la pista señala el comienzo de una palabra que falta', () {
    expect(play.hint(), const GridCell(0, 0));
    final afterLoja = play
        .select(const GridCell(0, 0), const GridCell(0, 3))
        .play;
    expect(afterLoja.hint(), anyOf(const GridCell(1, 0), const GridCell(3, 0)));
  });
}
