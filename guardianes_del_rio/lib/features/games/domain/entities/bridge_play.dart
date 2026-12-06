import 'dart:math' as math;

import 'game.dart';

/// Cómo se juega Destapa el puente (ADR-0038).
enum BridgeMode {
  /// Contra reloj: hay que aguantar el tiempo sin que la basura atorada tape
  /// el puente.
  timed,

  /// Sin tiempo: el río baja a la mitad de la velocidad, no se desborda y el
  /// reto se completa al sacar la meta de basura.
  relaxed,
}

enum BridgeTapResult {
  /// Era basura: se sacó antes de que llegara al puente.
  collected,

  /// Era parte del río (pez, hoja, ave): sigue su camino, sin castigo.
  letItPass,

  /// La partida terminó o eso todavía no se ve.
  ignored,
}

/// Algo que baja por un carril hacia el puente. [progress] va de 0 (entra
/// por arriba) a 1 (llega al puente); con menos de 0 todavía no se ve.
final class DriftingItem {
  const DriftingItem({
    required this.id,
    required this.item,
    required this.lane,
    required this.progress,
  });

  /// Único en la partida: lo que entra de nuevo es otro objeto.
  final int id;
  final RiverItem item;
  final int lane;
  final double progress;

  bool get visible => progress >= 0 && progress < 1;

  DriftingItem _moved(double delta) =>
      DriftingItem(id: id, item: item, lane: lane, progress: progress + delta);
}

/// Partida de Destapa el puente. Por cada carril bajan dos cosas; lo que se
/// saca o llega al puente deja lugar a lo siguiente de la lista del
/// contenido. El movimiento de la pantalla sale de [DriftingItem.progress], y
/// el reloj lo avanza la pantalla con [tick].
final class BridgePlay {
  BridgePlay._({
    required this.config,
    required this.mode,
    required List<DriftingItem> items,
    required this.spawned,
    required this.collected,
    required this.stuck,
    required this.disturbed,
    required this.remaining,
  }) : items = List.unmodifiable(items);

  /// Sin `timeLimit` en el contenido no hay contrarreloj.
  factory BridgePlay.start(
    BridgeConfig config, {
    BridgeMode mode = BridgeMode.relaxed,
  }) {
    final source = config.items;
    final items = <DriftingItem>[];
    for (var row = 0; row < perLane; row++) {
      for (var lane = 0; lane < lanes; lane++) {
        items.add(
          DriftingItem(
            id: items.length,
            item: source[items.length % source.length],
            lane: lane,
            // Entran de a uno: escalonados por carril y por fila.
            progress: -(row * 0.5 + lane * 0.17),
          ),
        );
      }
    }
    final timeLimit = config.timeLimit;
    return BridgePlay._(
      config: config,
      mode: timeLimit == null ? BridgeMode.relaxed : mode,
      items: items,
      spawned: items.length,
      collected: 0,
      stuck: 0,
      disturbed: 0,
      remaining: timeLimit ?? Duration.zero,
    );
  }

  static const lanes = 3;
  static const perLane = 2;

  /// Sin tiempo, todo baja a la mitad de la velocidad.
  static const relaxedSlowdown = 2;

  /// Distancia mínima entre dos cosas del mismo carril, para que no se tapen.
  static const _gap = 0.4;

  final BridgeConfig config;
  final BridgeMode mode;
  final List<DriftingItem> items;

  /// Cuántas cosas entraron al río: lo próximo es `config.items[spawned %
  /// length]`.
  final int spawned;
  final int collected;

  /// Basura que llegó al puente y lo está tapando.
  final int stuck;

  /// Seres vivos que se tocaron.
  final int disturbed;

  /// Tiempo que queda en el contrarreloj.
  final Duration remaining;

  bool get isTimed => mode == BridgeMode.timed;
  int get goal => config.goal;
  int get capacity => config.capacity;

  /// Lo que tarda algo en bajar hasta el puente en este modo.
  Duration get travelTime =>
      isTimed ? config.travelTime : config.travelTime * relaxedSlowdown;

  /// El tapón llenó el puente y el río se desbordó (solo contra reloj).
  bool get overflowed => isTimed && stuck >= capacity;
  bool get timeUp => isTimed && remaining <= Duration.zero;

  /// Ya no se puede tocar.
  bool get isOver => isTimed ? overflowed || timeUp : collected >= goal;

  /// El reto cuenta como completado (`game_completed`): contra reloj, se
  /// aguantó el tiempo sin desborde; sin tiempo, se llegó a la meta.
  bool get isComplete => isTimed ? timeUp && !overflowed : collected >= goal;

  (BridgePlay, BridgeTapResult) tap(int index) {
    final target = items[index];
    if (isOver || !target.visible) return (this, BridgeTapResult.ignored);
    if (!target.item.isTrash) {
      return (_copy(disturbed: disturbed + 1), BridgeTapResult.letItPass);
    }
    final next = [...items];
    _respawn(next, index, spawned);
    return (
      _copy(items: next, spawned: spawned + 1, collected: collected + 1),
      BridgeTapResult.collected,
    );
  }

  /// Avanza el río [elapsed]: lo que llega al puente se atora (si es basura)
  /// o pasa por debajo (si es parte del río).
  BridgePlay tick(Duration elapsed) {
    if (isOver) return this;
    final delta = elapsed.inMicroseconds / travelTime.inMicroseconds;
    final next = [for (final item in items) item._moved(delta)];
    var spawned = this.spawned;
    var stuck = this.stuck;
    for (var index = 0; index < next.length; index++) {
      if (next[index].progress < 1) continue;
      if (next[index].item.isTrash) stuck++;
      _respawn(next, index, spawned++);
    }
    final left = remaining - elapsed;
    return _copy(
      items: next,
      spawned: spawned,
      stuck: stuck,
      remaining: isTimed && !left.isNegative ? left : Duration.zero,
    );
  }

  /// Pone en el lugar [index] la cosa número [serial] de la lista, arriba de
  /// su carril y detrás de lo que ya baja por él.
  void _respawn(List<DriftingItem> slots, int index, int serial) {
    final source = config.items;
    final lane = slots[index].lane;
    var start = -0.1;
    for (var other = 0; other < slots.length; other++) {
      if (other == index || slots[other].lane != lane) continue;
      start = math.min(start, slots[other].progress - _gap);
    }
    slots[index] = DriftingItem(
      id: serial,
      item: source[serial % source.length],
      lane: lane,
      progress: start,
    );
  }

  BridgePlay _copy({
    List<DriftingItem>? items,
    int? spawned,
    int? collected,
    int? stuck,
    int? disturbed,
    Duration? remaining,
  }) => BridgePlay._(
    config: config,
    mode: mode,
    items: items ?? this.items,
    spawned: spawned ?? this.spawned,
    collected: collected ?? this.collected,
    stuck: stuck ?? this.stuck,
    disturbed: disturbed ?? this.disturbed,
    remaining: remaining ?? this.remaining,
  );
}
