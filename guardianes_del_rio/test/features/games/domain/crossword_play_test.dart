import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/crossword_play.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/game.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/grid_cell.dart';

import '../../../helpers/fake_game_repository.dart';

/// Las 6 pistas del crucigrama de la página C7 del periódico.
List<CrosswordClue> periodicoClues() => const [
  CrosswordClue(
    direction: CrosswordDirection.vertical,
    clue: 'Plantas que crecen cerca del río',
    answer: 'VEGETACION',
  ),
  CrosswordClue(
    direction: CrosswordDirection.vertical,
    clue: 'Río principal de la ciudad de Loja',
    answer: 'ZAMORA',
  ),
  CrosswordClue(
    direction: CrosswordDirection.vertical,
    clue: 'Elemento indispensable para la vida',
    answer: 'AGUA',
  ),
  CrosswordClue(
    direction: CrosswordDirection.horizontal,
    clue: 'Conjunto de seres vivos y su entorno',
    answer: 'ECOSISTEMA',
  ),
  CrosswordClue(
    direction: CrosswordDirection.horizontal,
    clue: 'Acción necesaria para proteger el río',
    answer: 'CUIDAR',
  ),
  CrosswordClue(
    direction: CrosswordDirection.horizontal,
    clue: 'Zona natural que bordea el río',
    answer: 'RIBERA',
  ),
];

void main() {
  group('CrosswordLayout con las pistas del periódico', () {
    late CrosswordLayout layout;

    setUp(() => layout = CrosswordLayout.build(periodicoClues()));

    test('cabe a 360 de ancho y conserva la dirección de cada pista', () {
      expect(layout.columns, lessThanOrEqualTo(12));
      expect(layout.entries, hasLength(6));
      for (final (index, entry) in layout.entries.indexed) {
        expect(entry.direction, periodicoClues()[index].direction);
      }
    });

    test('dos respuestas que comparten una celda tienen la misma letra', () {
      final letters = <GridCell, String>{};
      for (final entry in layout.entries) {
        for (final (index, cell) in entry.cells.indexed) {
          final previous = letters[cell];
          if (previous != null) expect(previous, entry.answer[index]);
          letters[cell] = entry.answer[index];
        }
      }
    });

    test('todas las respuestas quedan unidas en una sola cuadrícula', () {
      final cellsOf = [for (final entry in layout.entries) entry.cells.toSet()];
      final reached = {0};
      var grew = true;
      while (grew) {
        grew = false;
        for (var i = 0; i < cellsOf.length; i++) {
          if (reached.contains(i)) continue;
          if (reached.any(
            (j) => cellsOf[i].intersection(cellsOf[j]).isNotEmpty,
          )) {
            reached.add(i);
            grew = true;
          }
        }
      }
      expect(reached, hasLength(6));
    });

    test('numera en orden de lectura, empezando por 1', () {
      final numbers = layout.entries.map((entry) => entry.number).toSet();
      expect(numbers.reduce((a, b) => a < b ? a : b), 1);
      for (final entry in layout.entries) {
        expect(layout.numberAt(entry.start), entry.number);
      }
    });
  });

  test('si no se pueden cruzar, cada respuesta va en su fila', () {
    final layout = CrosswordLayout.build(const [
      CrosswordClue(
        direction: CrosswordDirection.horizontal,
        clue: 'a',
        answer: 'SOL',
      ),
      CrosswordClue(
        direction: CrosswordDirection.vertical,
        clue: 'b',
        answer: 'PIE',
      ),
    ]);

    expect(layout.entries.map((entry) => entry.start), [
      const GridCell(0, 0),
      const GridCell(2, 0),
    ]);
  });

  group('CrosswordPlay', () {
    late CrosswordPlay play;

    setUp(() => play = CrosswordPlay.start(sampleCrossword()));

    test('acepta la respuesta sin importar mayúsculas, tildes ni espacios', () {
      final (next, result) = play.answer(0, ' agüa ');

      expect(result, CrosswordAnswerResult.correct);
      expect(next.solved, {0});
    });

    test('distingue el largo equivocado de la respuesta equivocada', () {
      expect(play.answer(1, 'RIO').$2, CrosswordAnswerResult.wrongLength);
      expect(play.answer(1, 'CAUSA').$2, CrosswordAnswerResult.incorrect);
    });

    test('las respuestas resueltas dejan ver letras de la que las cruza', () {
      final (next, _) = play.answer(0, 'AGUA');
      final known = next.knownLetters(1);

      expect(known.whereType<String>(), isNotEmpty);
      expect(next.answer(0, 'AGUA').$2, CrosswordAnswerResult.alreadySolved);
      expect(next.answer(1, 'CAUCE').$1.isComplete, isTrue);
    });
  });
}
