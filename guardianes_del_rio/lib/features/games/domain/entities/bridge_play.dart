import 'game.dart';

/// A dónde se lleva lo que tapa el puente.
enum BridgeTarget {
  /// La basura sale del río.
  container,

  /// Los seres vivos y las hojas siguen su camino.
  downstream,
}

enum BridgeDropResult {
  /// Era su sitio: el arco queda con una cosa menos.
  placed,

  /// No era su sitio: vuelve al arco y se explica.
  wrongPlace,

  /// En ese arco ya no hay nada.
  ignored,
}

/// Partida de Destapa el puente (ADR-0044): el puente ya está tapado y no hay
/// reloj. Cada arco tiene una pila; solo se mueve lo de encima, y al vaciarla
/// el agua vuelve a pasar por ahí.
final class BridgePlay {
  BridgePlay._({
    required this.config,
    required List<List<RiverItem>> piles,
    required this.collected,
    required this.released,
    required this.mistakes,
  }) : piles = List.unmodifiable(piles);

  /// Reparte el contenido entre los arcos, de a uno y en orden.
  factory BridgePlay.start(BridgeConfig config) => BridgePlay._(
    config: config,
    piles: [
      for (var arch = 0; arch < BridgeConfig.arches; arch++)
        [
          for (var i = arch; i < config.items.length; i += BridgeConfig.arches)
            config.items[i],
        ],
    ],
    collected: 0,
    released: 0,
    mistakes: 0,
  );

  final BridgeConfig config;

  /// Lo que tapa cada arco; lo primero de cada lista es lo de encima.
  final List<List<RiverItem>> piles;

  /// Basura que ya está en el contenedor.
  final int collected;

  /// Seres vivos y hojas que siguieron río abajo.
  final int released;

  /// Veces que algo se llevó al sitio equivocado.
  final int mistakes;

  int get total => config.items.length;
  int get moved => collected + released;
  int get openArches => piles.where((pile) => pile.isEmpty).length;

  /// Cuánto falta para que el agua baje del todo: de 1 a 0.
  double get waterLevel => 1 - moved / total;
  bool get isComplete => moved == total;

  /// Lo único que se puede mover de un arco, o `null` si ya está libre.
  RiverItem? topOf(int arch) => piles[arch].firstOrNull;

  /// Lleva lo de encima del arco [arch] a [target].
  (BridgePlay, BridgeDropResult) drop(int arch, BridgeTarget target) {
    final item = topOf(arch);
    if (item == null) return (this, BridgeDropResult.ignored);
    final home = item.isTrash
        ? BridgeTarget.container
        : BridgeTarget.downstream;
    if (target != home) {
      return (_copy(mistakes: mistakes + 1), BridgeDropResult.wrongPlace);
    }
    return (
      _copy(
        piles: [
          for (var i = 0; i < piles.length; i++)
            i == arch ? piles[i].sublist(1) : piles[i],
        ],
        collected: item.isTrash ? collected + 1 : collected,
        released: item.isTrash ? released : released + 1,
      ),
      BridgeDropResult.placed,
    );
  }

  BridgePlay _copy({
    List<List<RiverItem>>? piles,
    int? collected,
    int? released,
    int? mistakes,
  }) => BridgePlay._(
    config: config,
    piles: piles ?? this.piles,
    collected: collected ?? this.collected,
    released: released ?? this.released,
    mistakes: mistakes ?? this.mistakes,
  );
}
