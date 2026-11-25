import 'game.dart';

/// Cómo se juega el Limpiador (ADR-0028).
enum CleanerMode {
  /// Contra reloj: se saca toda la basura que se pueda antes de que se acabe
  /// el tiempo, y tocar un ser vivo resta segundos.
  timed,

  /// Sin tiempo: la basura que no se toca sigue dando vueltas hasta que
  /// alguien la saca.
  relaxed,
}

enum CleanerTapResult {
  /// Era basura: se sacó del río.
  collected,

  /// Era parte del río (pez, hoja, ave): se va nadando, sin castigo.
  letItPass,

  /// Era parte del río y se jugaba contra reloj: se pierden segundos.
  penalized,

  /// La partida ya terminó.
  ignored,
}

/// Partida del Limpiador de Ríos. El río tiene [slotCount] lugares: lo que se
/// toca se va y llega lo siguiente de la lista del contenido. El movimiento es
/// solo de la pantalla (y se apaga con "reducir movimiento"); aquí está lo que
/// cuenta. El reloj lo avanza la pantalla con [tick].
final class RiverCleanerPlay {
  RiverCleanerPlay._({
    required this.config,
    required this.mode,
    required List<RiverItem> slots,
    required this.nextItem,
    required this.collected,
    required this.passed,
    required this.remaining,
  }) : slots = List.unmodifiable(slots);

  /// Sin `timeLimit` en el contenido no hay contrarreloj: se juega sin tiempo.
  factory RiverCleanerPlay.start(
    RiverCleanerConfig config, {
    int slotCount = 6,
    CleanerMode mode = CleanerMode.relaxed,
  }) {
    final items = config.items;
    final timeLimit = config.timeLimit;
    return RiverCleanerPlay._(
      config: config,
      mode: timeLimit == null ? CleanerMode.relaxed : mode,
      slots: [
        for (var index = 0; index < slotCount; index++)
          items[index % items.length],
      ],
      nextItem: slotCount % items.length,
      collected: 0,
      passed: 0,
      remaining: timeLimit ?? Duration.zero,
    );
  }

  final RiverCleanerConfig config;
  final CleanerMode mode;

  /// Lo que hay ahora en cada lugar del río.
  final List<RiverItem> slots;

  /// Índice en `config.items` de lo próximo que llega.
  final int nextItem;
  final int collected;

  /// Seres vivos que se tocaron.
  final int passed;

  /// Tiempo que queda en el contrarreloj.
  final Duration remaining;

  int get goal => config.goal;
  bool get isTimed => mode == CleanerMode.timed;
  bool get reachedGoal => collected >= goal;
  bool get timeUp => isTimed && remaining <= Duration.zero;

  /// Ya no se puede tocar: sin tiempo, al llegar a la meta; contra reloj, al
  /// acabarse el tiempo, aunque la meta se haya pasado (cuenta para el récord).
  bool get isOver => isTimed ? timeUp : reachedGoal;

  /// El reto cuenta como completado (`game_completed`): terminó con la meta.
  bool get isComplete => isOver && reachedGoal;

  (RiverCleanerPlay, CleanerTapResult) tap(int slot) {
    if (isOver) return (this, CleanerTapResult.ignored);
    final item = slots[slot];
    final items = config.items;
    final penalized = !item.isTrash && isTimed;
    final left = remaining - (penalized ? config.penalty : Duration.zero);
    final next = RiverCleanerPlay._(
      config: config,
      mode: mode,
      slots: [...slots]..[slot] = items[nextItem],
      nextItem: (nextItem + 1) % items.length,
      collected: collected + (item.isTrash ? 1 : 0),
      passed: passed + (item.isTrash ? 0 : 1),
      remaining: left.isNegative ? Duration.zero : left,
    );
    final result = switch ((item.isTrash, penalized)) {
      (true, _) => CleanerTapResult.collected,
      (false, true) => CleanerTapResult.penalized,
      (false, false) => CleanerTapResult.letItPass,
    };
    return (next, result);
  }

  /// Avanza el reloj [elapsed]; sin contrarreloj o con el tiempo acabado, no
  /// cambia nada.
  RiverCleanerPlay tick(Duration elapsed) {
    if (!isTimed || timeUp) return this;
    final left = remaining - elapsed;
    return RiverCleanerPlay._(
      config: config,
      mode: mode,
      slots: slots,
      nextItem: nextItem,
      collected: collected,
      passed: passed,
      remaining: left.isNegative ? Duration.zero : left,
    );
  }
}
