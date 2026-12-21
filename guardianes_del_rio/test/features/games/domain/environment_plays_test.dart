import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/bridge_play.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/drain_play.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/game.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/riverbank_play.dart';

// Las mecánicas de ADR-0038: Destapa el puente, Antes de que llegue al río y
// Ribera viva.

const _trash = RiverItem(name: 'Funda', isTrash: true);
const _fish = RiverItem(name: 'Pez', isTrash: false);

BridgeConfig _bridge() =>
    BridgeConfig(items: const [_trash, _fish, _trash, _fish, _trash, _trash]);

void main() {
  group('BridgePlay', () {
    test('reparte las cosas entre los arcos y el agua empieza arriba', () {
      final play = BridgePlay.start(_bridge());

      expect(play.piles, hasLength(BridgeConfig.arches));
      expect(play.piles.map((pile) => pile.length), everyElement(2));
      expect(play.topOf(0), _trash);
      expect(play.topOf(1), _fish);
      expect(play.waterLevel, 1);
      expect(play.openArches, 0);
    });

    test('lo que va a su sitio sale del arco y baja el agua', () {
      final (play, result) = BridgePlay.start(_bridge())
          .drop(0, BridgeTarget.container);

      expect(result, BridgeDropResult.placed);
      expect(play.collected, 1);
      // Debajo estaba el pez: recién ahora se puede mover.
      expect(play.topOf(0), _fish);
      expect(play.waterLevel, closeTo(5 / 6, 0.001));
    });

    test('lo que va al sitio equivocado vuelve al arco y se cuenta', () {
      var (play, result) = BridgePlay.start(_bridge())
          .drop(0, BridgeTarget.downstream);
      expect(result, BridgeDropResult.wrongPlace);

      (play, result) = play.drop(1, BridgeTarget.container);
      expect(result, BridgeDropResult.wrongPlace);
      expect(play.mistakes, 2);
      expect(play.moved, 0);
      expect(play.topOf(0), _trash);
    });

    test('un arco se libera al vaciarlo y ya no se puede mover nada', () {
      final play = BridgePlay.start(_bridge())
          .drop(0, BridgeTarget.container)
          .$1
          .drop(0, BridgeTarget.downstream)
          .$1;

      expect(play.openArches, 1);
      expect(play.isComplete, isFalse);
      final (same_, result) = play.drop(0, BridgeTarget.container);
      expect(result, BridgeDropResult.ignored);
      expect(same_, same(play));
    });

    test('con los tres arcos libres, el reto se completa', () {
      var play = BridgePlay.start(_bridge());
      for (var arch = 0; arch < BridgeConfig.arches; arch++) {
        while (play.topOf(arch) != null) {
          final item = play.topOf(arch)!;
          play = play
              .drop(
                arch,
                item.isTrash ? BridgeTarget.container : BridgeTarget.downstream,
              )
              .$1;
        }
      }

      expect(play.isComplete, isTrue);
      expect(play.openArches, 3);
      expect((play.collected, play.released), (4, 2));
      expect(play.waterLevel, 0);
    });
  });

  group('DrainPlay', () {
    const categories = [
      ClassifyCategory(id: 'organic', label: 'Orgánico'),
      ClassifyCategory(id: 'apart', label: 'Aparte'),
    ];
    final config = DrainConfig(
      categories: categories,
      cards: const [
        ClassifyCard(text: 'Pilas', answer: 'apart', explanation: 'Aparte.'),
        ClassifyCard(text: 'Cáscaras', answer: 'organic', explanation: 'Va.'),
        ClassifyCard(text: 'Medicinas', answer: 'apart', explanation: 'Va.'),
      ],
      timePerCard: const Duration(seconds: 10),
    );

    test('separar bien deja el agua limpia', () {
      final (play, outcome) = DrainPlay.start(config).choose('apart');

      expect(outcome, DrainOutcome.right);
      expect(play.answered, isTrue);
      expect(play.riverHealth, 1);
    });

    test('separar mal ensucia el río y no deja cambiar la respuesta', () {
      final (play, outcome) = DrainPlay.start(config).choose('organic');

      expect(outcome, DrainOutcome.wrong);
      expect(play.pollutedCount, 1);
      expect(play.riverHealth, closeTo(2 / 3, 0.001));
      expect(play.choose('apart').$2, isNull);
    });

    test('una categoría que no existe no cuenta', () {
      final play = DrainPlay.start(config);
      expect(play.choose('rio').$2, isNull);
    });

    test('con tiempo, el objeto que no se decide llega al río', () {
      var play = DrainPlay.start(config, mode: DrainMode.timed);
      play = play.tick(const Duration(seconds: 9));
      expect(play.answered, isFalse);
      expect(play.remaining, const Duration(seconds: 1));

      play = play.tick(const Duration(seconds: 1));
      expect(play.outcome, DrainOutcome.reachedRiver);
      expect(play.answer, isNull);
      expect(play.pollutedCount, 1);

      // El siguiente objeto empieza con su tiempo completo.
      play = play.next();
      expect(play.index, 1);
      expect(play.remaining, const Duration(seconds: 10));
    });

    test('sin tiempo, el reloj no corre', () {
      final play = DrainPlay.start(config);
      expect(play.tick(const Duration(minutes: 1)), same(play));
    });

    test('sin tiempo en el contenido, se juega sin tiempo', () {
      final relaxed = DrainConfig(categories: categories, cards: config.cards);
      expect(
        DrainPlay.start(relaxed, mode: DrainMode.timed).mode,
        DrainMode.relaxed,
      );
    });

    test('se completa al pasar por todos, aunque haya errores', () {
      var play = DrainPlay.start(config, mode: DrainMode.timed);
      play = play.choose('apart').$1.next();
      play = play.tick(const Duration(seconds: 10)).next();
      expect(play.next(), same(play), reason: 'Sin decidir no se avanza');
      play = play.choose('organic').$1;

      expect(play.isLast, isTrue);
      expect(play.isComplete, isTrue);
      expect(play.rightCount, 1);
      expect(play.pollutedCount, 2);
    });
  });

  group('RiverbankPlay', () {
    RiverbankChoice choice(String label, {required bool good}) =>
        RiverbankChoice(label: label, isGood: good, explanation: label);
    final config = RiverbankConfig([
      RiverbankStretch(
        place: 'Capulí I',
        problem: 'La orilla se desmorona.',
        choices: [
          choice('Escombros', good: false),
          choice('Sauces', good: true),
          choice('Talar', good: false),
        ],
        visitor: const RiverbankVisitor(message: 'Volvió el mirlo'),
      ),
      RiverbankStretch(
        place: 'Jipiro',
        problem: 'Un claro sin árboles.',
        choices: [
          choice('Guayacanes', good: true),
          choice('Quitar', good: false),
        ],
        visitor: const RiverbankVisitor(message: 'Volvieron las aves'),
      ),
    ]);

    test('lo que daña la orilla queda descartado y se prueba otra vez', () {
      final (play, result) = RiverbankPlay.start(config).choose(0);

      expect(result, RiverbankResult.wrong);
      expect(play.isRuledOut(0), isTrue);
      expect(play.isRestored, isFalse);
      expect(play.lastChoiceMade?.label, 'Escombros');
      expect(play.choose(0).$2, RiverbankResult.ignored);
      expect(play.next(), same(play), reason: 'Sin restaurar no se avanza');
    });

    test('lo que protege la orilla la restaura', () {
      final (play, result) = RiverbankPlay.start(config).choose(1);

      expect(result, RiverbankResult.restored);
      expect(play.isRestored, isTrue);
      expect(play.restoredCount, 1);
      expect(play.choose(0).$2, RiverbankResult.ignored);
    });

    test('una opción que no existe no cuenta', () {
      expect(RiverbankPlay.start(config).choose(7).$2, RiverbankResult.ignored);
    });

    test('se completa al restaurar todos y cuenta los intentos de más', () {
      var play = RiverbankPlay.start(config);
      play = play.choose(0).$1.choose(2).$1.choose(1).$1.next();
      expect(play.index, 1);
      expect(play.lastChoiceMade, isNull);
      play = play.choose(0).$1;

      expect(play.isComplete, isTrue);
      expect(play.extraAttempts, 2);
    });
  });
}
