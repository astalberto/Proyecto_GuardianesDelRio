import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/classify_play.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/estimate_play.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/game.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/river_cleaner_play.dart';

import '../../../helpers/fake_game_repository.dart';

void main() {
  group('ClassifyPlay', () {
    late ClassifyPlay play;

    setUp(() => play = ClassifyPlay.start(sampleReportCheck()));

    test('acierta con la categoría de la tarjeta y explica si no', () {
      final (wrong, result) = play.choose('no_need');
      expect(result, ClassifyResult.wrong);
      expect(wrong.answer, 'no_need');
      expect(wrong.isRight(0), isFalse);

      final (right, ok) = ClassifyPlay.start(sampleReportCheck())
          .choose('report');
      expect(ok, ClassifyResult.right);
      expect(right.rightCount, 1);
    });

    test('cada tarjeta se responde una sola vez', () {
      final answered = play.choose('report').$1;

      expect(answered.choose('no_need').$2, ClassifyResult.ignored);
      expect(answered.answer, 'report');
    });

    test('una categoría que no existe no cuenta', () {
      expect(play.choose('compartir').$2, ClassifyResult.ignored);
      expect(play.answered, isFalse);
    });

    test('pasa a la siguiente solo después de responder', () {
      expect(play.next().index, 0);
      expect(play.choose('report').$1.next().index, 1);
    });

    test('se completa al responder todas, aunque haya errores', () {
      var current = play;
      for (final answer in ['report', 'report', 'no_need']) {
        current = current.choose(answer).$1;
        if (!current.isLast) current = current.next();
      }

      expect(current.isComplete, isTrue);
      expect(current.rightCount, 2);
      expect(current.next().index, current.index, reason: 'no hay más');
    });
  });

  group('EstimatePlay', () {
    late EstimatePlay play;

    setUp(() => play = EstimatePlay.start(sampleEstimate()));

    test('el deslizador empieza a la mitad, en un paso exacto', () {
      expect(EstimatePlay.startValue(play.question), 75);
    });

    test('ajusta lo estimado al rango y al paso', () {
      final question = play.question;

      expect(EstimatePlay.snap(question, 76.4), 76);
      expect(EstimatePlay.snap(question, -5), 0);
      expect(EstimatePlay.snap(question, 999), 150);
    });

    test('dice qué tan cerca quedó sobre el rango de la pregunta', () {
      final question = play.question;

      expect(Closeness.of(question, 76), Closeness.exact);
      expect(Closeness.of(question, 90), Closeness.veryClose);
      expect(Closeness.of(question, 110), Closeness.close);
      expect(Closeness.of(question, 10), Closeness.far);
    });

    test('una pregunta comprobada no cambia', () {
      final (checked, closeness) = play.check(76);
      expect(closeness, Closeness.exact);

      final (again, sameCloseness) = checked.check(10);
      expect(again.guess, 76);
      expect(sameCloseness, Closeness.exact);
    });

    test('se completa al comprobar todas y cuenta las buenas', () {
      final first = play.check(76).$1.next();
      expect(first.index, 1);
      final done = first.check(20).$1;

      expect(done.isComplete, isTrue);
      expect(done.goodCount, 1);
      expect(done.closenessAt(1), Closeness.far);
    });

    test('no pasa a la siguiente sin comprobar', () {
      expect(play.next().index, 0);
    });
  });

  group('RiverCleanerPlay sin tiempo', () {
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

    test('el reloj no corre', () {
      expect(play.isTimed, isFalse);
      expect(play.tick(const Duration(minutes: 5)).isOver, isFalse);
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

  group('RiverCleanerPlay contra reloj', () {
    late RiverCleanerPlay play;

    setUp(
      () => play = RiverCleanerPlay.start(
        sampleCleaner(),
        slotCount: 3,
        mode: CleanerMode.timed,
      ),
    );

    test('empieza con el tiempo del contenido y lo descuenta', () {
      expect(play.remaining, const Duration(seconds: 60));
      expect(
        play.tick(const Duration(seconds: 1)).remaining,
        const Duration(seconds: 59),
      );
    });

    test('tocar un ser vivo resta segundos', () {
      final (penalized, result) = play.tap(1);

      expect(result, CleanerTapResult.penalized);
      expect(penalized.remaining, const Duration(seconds: 57));
    });

    test('pasar la meta no termina la partida: sigue hasta el tiempo', () {
      final goal = play.tap(0).$1.tap(2).$1;
      expect(goal.reachedGoal, isTrue);
      expect(goal.isOver, isFalse);

      final over = goal.tick(const Duration(seconds: 60));
      expect(over.isOver, isTrue);
      expect(over.isComplete, isTrue);
      expect(over.tap(0).$2, CleanerTapResult.ignored);
    });

    test('sin llegar a la meta, el tiempo se acaba sin completar', () {
      final over = play.tick(const Duration(seconds: 90));

      expect(over.remaining, Duration.zero);
      expect(over.isOver, isTrue);
      expect(over.isComplete, isFalse);
    });

    test('sin tiempo en el contenido, se juega sin reloj', () {
      final timed = sampleCleaner();
      final relaxed = RiverCleanerPlay.start(
        RiverCleanerConfig(goal: timed.goal, items: timed.items),
        mode: CleanerMode.timed,
      );

      expect(relaxed.isTimed, isFalse);
    });
  });
}
