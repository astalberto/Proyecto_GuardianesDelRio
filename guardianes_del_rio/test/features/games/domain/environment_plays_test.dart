import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/bridge_play.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/drain_play.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/game.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/riverbank_play.dart';

// Las mecánicas de ADR-0038: Destapa el puente, Antes de que llegue al río y
// Ribera viva.

const _trash = RiverItem(name: 'Funda', isTrash: true);
const _fish = RiverItem(name: 'Pez', isTrash: false);

BridgeConfig _bridge({Duration? timeLimit = const Duration(seconds: 20)}) =>
    BridgeConfig(
      goal: 3,
      capacity: 2,
      travelTime: const Duration(seconds: 4),
      items: const [_trash, _fish],
      timeLimit: timeLimit,
    );

/// El primer objeto visible del tipo pedido.
int _visible(BridgePlay play, {required bool trash}) => play.items.indexWhere(
  (drifting) => drifting.visible && drifting.item.isTrash == trash,
);

void main() {
  group('BridgePlay', () {
    test('empieza con dos cosas por carril, escalonadas desde arriba', () {
      final play = BridgePlay.start(_bridge(), mode: BridgeMode.timed);

      expect(play.items, hasLength(BridgePlay.lanes * BridgePlay.perLane));
      expect(play.items.first.progress, 0);
      expect(play.items.where((drifting) => drifting.visible), hasLength(1));
      expect(play.remaining, const Duration(seconds: 20));
    });

    test('sin contrarreloj en el contenido, se juega sin tiempo', () {
      final play = BridgePlay.start(
        _bridge(timeLimit: null),
        mode: BridgeMode.timed,
      );
      expect(play.mode, BridgeMode.relaxed);
    });

    test('sacar basura la reemplaza arriba de su carril con otro objeto', () {
      final play = BridgePlay.start(_bridge(), mode: BridgeMode.timed);
      final index = _visible(play, trash: true);
      final before = play.items[index];

      final (next, result) = play.tap(index);

      expect(result, BridgeTapResult.collected);
      expect(next.collected, 1);
      expect(next.items[index].lane, before.lane);
      expect(next.items[index].visible, isFalse);
      expect(next.items[index].id, isNot(before.id));
    });

    test('tocar un ser vivo lo deja pasar, sin castigo pero se cuenta', () {
      var play = BridgePlay.start(_bridge(), mode: BridgeMode.timed);
      // El pez entra segundo, por el carril del medio.
      play = play.tick(const Duration(seconds: 1));
      final index = _visible(play, trash: false);

      final (next, result) = play.tap(index);

      expect(result, BridgeTapResult.letItPass);
      expect(next.disturbed, 1);
      expect(next.items[index], same(play.items[index]));
      expect(next.remaining, play.remaining);
    });

    test('lo que todavía no entra no se puede tocar', () {
      final play = BridgePlay.start(_bridge(), mode: BridgeMode.timed);
      final hidden = play.items.indexWhere((drifting) => !drifting.visible);
      expect(play.tap(hidden).$2, BridgeTapResult.ignored);
    });

    test('la basura que llega al puente se atora; los seres vivos pasan', () {
      var play = BridgePlay.start(_bridge(), mode: BridgeMode.timed);
      // En 4 s llega al puente la primera funda (carril 0, sin pez delante).
      play = play.tick(const Duration(seconds: 4));
      expect(play.stuck, 1);
      expect(play.isOver, isFalse);
      // El pez del carril 1 también llegó en este tiempo, y no cuenta.
      play = play.tick(const Duration(milliseconds: 700));
      expect(play.stuck, 1);
    });

    test('con el tapón lleno el río se desborda y el reto no se completa', () {
      var play = BridgePlay.start(_bridge(), mode: BridgeMode.timed);
      while (!play.isOver) {
        play = play.tick(const Duration(milliseconds: 500));
      }

      expect(play.overflowed, isTrue);
      expect(play.stuck, 2);
      expect(play.isComplete, isFalse);
      expect(play.tick(const Duration(seconds: 1)), same(play));
      expect(play.tap(0).$2, BridgeTapResult.ignored);
    });

    test('aguantar el tiempo sin desborde completa el reto', () {
      var play = BridgePlay.start(_bridge(), mode: BridgeMode.timed);
      while (!play.isOver) {
        for (var index = 0; index < play.items.length; index++) {
          if (play.items[index].visible && play.items[index].item.isTrash) {
            play = play.tap(index).$1;
          }
        }
        play = play.tick(const Duration(milliseconds: 200));
      }

      expect(play.timeUp, isTrue);
      expect(play.overflowed, isFalse);
      expect(play.isComplete, isTrue);
      expect(play.collected, greaterThan(play.goal));
    });

    test(
      'sin tiempo, el río va a la mitad de la velocidad y no se desborda',
      () {
        var play = BridgePlay.start(_bridge(), mode: BridgeMode.relaxed);
        expect(play.travelTime, const Duration(seconds: 8));

        play = play.tick(const Duration(seconds: 30));
        expect(play.stuck, greaterThan(play.capacity));
        expect(play.isOver, isFalse);
        expect(play.remaining, Duration.zero);

        var turns = 0;
        while (!play.isComplete && turns++ < 500) {
          final index = _visible(play, trash: true);
          play = index < 0
              ? play.tick(const Duration(milliseconds: 500))
              : play.tap(index).$1;
        }
        expect(play.collected, play.goal);
        expect(play.isOver, isTrue);
      },
    );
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
