import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/choice_rounds_play.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/game.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/grid_cell.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/match_play.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/maze_play.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/river_cleaner_play.dart';

import '../../../helpers/fake_game_repository.dart';

void main() {
  group('ChoiceRoundsPlay', () {
    late ChoiceRoundsPlay play;

    setUp(() => play = ChoiceRoundsPlay.start(sampleDetective()));

    test('encontrar: las correctas suman y las otras solo se marcan', () {
      final (wrong, notThisOne) = play.tap(1);
      expect(notThisOne, ChoiceTapResult.notThisOne);
      expect(wrong.dismissed, {1});
      expect(wrong.selected, isEmpty);

      final (found, result) = wrong.tap(0);
      expect(result, ChoiceTapResult.found);
      expect(found.roundComplete, isFalse);
      expect(found.tap(0).$2, ChoiceTapResult.ignored, reason: 'ya tocada');
      expect(found.tap(1).$2, ChoiceTapResult.ignored, reason: 'ya descartada');
    });

    test('pasa de ronda solo cuando la actual terminó', () {
      expect(play.nextRound().roundIndex, 0);

      final done = play.tap(0).$1.tap(2).$1;
      expect(done.roundComplete, isTrue);
      expect(done.isComplete, isFalse, reason: 'quedan rondas');

      final last = done.nextRound();
      expect(last.roundIndex, 1);
      expect(last.selected, isEmpty);
    });

    test('elegir: cualquier opción vale y cierra la ronda', () {
      final last = play.tap(0).$1.tap(2).$1.nextRound();
      final (chosen, result) = last.tap(1);

      expect(result, ChoiceTapResult.chosen);
      expect(chosen.isComplete, isTrue);
      expect(chosen.tap(0).$2, ChoiceTapResult.ignored);
    });

    test('colorear: hay que tocar todas', () {
      final color = ChoiceRoundsPlay.start(
        ChoiceRoundsConfig([
          ChoiceRound(
            prompt: 'Colorea',
            mode: ChoiceMode.color,
            options: const [
              ChoiceOption(text: 'Agua', correct: true),
              ChoiceOption(text: 'Árboles', correct: true),
            ],
          ),
        ]),
      );

      final (one, result) = color.tap(0);
      expect(result, ChoiceTapResult.colored);
      expect(one.isComplete, isFalse);
      expect(one.tap(1).$1.isComplete, isTrue);
    });
  });

  group('MatchPlay', () {
    late MatchPlay play;

    setUp(() => play = MatchPlay.start(sampleMatch()));

    test('la columna derecha no queda alineada con su concepto', () {
      for (var row = 0; row < play.rightOrder.length; row++) {
        expect(play.rightOrder[row], isNot(row));
      }
    });

    test('une en cualquier orden y suelta lo que no es pareja', () {
      final (waiting, first) = play.tapRight(1);
      expect(first, MatchResult.waiting);

      final (missed, miss) = waiting.tapLeft(0);
      expect(miss, MatchResult.notAPair);
      expect(missed.selectedLeft, isNull);
      expect(missed.selectedRight, isNull);

      final (matched, hit) = missed.tapLeft(1).$1.tapRight(1);
      expect(hit, MatchResult.matched);
      expect(matched.isMatched(1), isTrue);
      expect(matched.tapLeft(1).$2, MatchResult.ignored);
      expect(matched.tapLeft(0).$1.tapRight(0).$1.isComplete, isTrue);
    });
  });

  group('MazePlay', () {
    late MazePlay play;

    setUp(() => play = MazePlay.start(sampleMaze()));

    test('no atraviesa muros ni bordes', () {
      expect(play.move(MazeDirection.down).$2, MazeMoveResult.blocked);
      expect(play.move(MazeDirection.up).$2, MazeMoveResult.blocked);
      expect(play.position, const GridCell(0, 0));
    });

    test('la alcantarilla tapada se limpia primero y después se pasa', () {
      final (step, moved) = play.move(MazeDirection.right);
      expect(moved, MazeMoveResult.moved);

      final (cleaned, cleared) = step.move(MazeDirection.right);
      expect(cleared, MazeMoveResult.cleared);
      expect(cleaned.position, const GridCell(0, 1), reason: 'no avanza');
      expect(cleaned.tileAt(const GridCell(0, 2)), MazeTile.open);

      final arrived = cleaned
          .move(MazeDirection.right)
          .$1
          .move(MazeDirection.down)
          .$1
          .move(MazeDirection.down);
      expect(arrived.$2, MazeMoveResult.reachedGoal);
      expect(arrived.$1.isComplete, isTrue);
      expect(arrived.$1.moves, 4);
    });

    test('tocar una casilla vecina mueve; una lejana, no', () {
      expect(play.moveTo(const GridCell(0, 1)).$2, MazeMoveResult.moved);
      expect(play.moveTo(const GridCell(0, 2)).$2, MazeMoveResult.blocked);
    });
  });

  group('RiverCleanerPlay', () {
    late RiverCleanerPlay play;

    setUp(() => play = RiverCleanerPlay.start(sampleCleaner(), slotCount: 3));

    test('la basura suma; lo que es del río se va sin castigo', () {
      final (passed, letItPass) = play.tap(1);
      expect(letItPass, CleanerTapResult.letItPass);
      expect(passed.collected, 0);
      expect(passed.passed, 1);

      final (collected, result) = passed.tap(0);
      expect(result, CleanerTapResult.collected);
      expect(collected.collected, 1);
    });

    test('lo tocado se reemplaza por lo siguiente de la lista', () {
      expect(play.slots.map((item) => item.name), ['Botella', 'Pez', 'Lata']);
      expect(
        play.tap(0).$1.slots.first.name,
        'Botella',
        reason: 'vuelve a empezar',
      );
    });

    test('termina al llegar a la meta y después ignora los toques', () {
      final done = play.tap(0).$1.tap(2).$1;

      expect(done.isComplete, isTrue);
      expect(done.tap(0).$2, CleanerTapResult.ignored);
    });

    test('nunca se queda sin basura que sacar', () {
      var current = RiverCleanerPlay.start(sampleCleaner());
      for (var turn = 0; turn < 50; turn++) {
        expect(current.slots.any((item) => item.isTrash), isTrue);
        final nature = current.slots.indexWhere((item) => !item.isTrash);
        if (nature < 0) break;
        current = current.tap(nature).$1;
      }
    });
  });
}
