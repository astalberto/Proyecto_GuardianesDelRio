import 'game.dart';

enum CleanerTapResult {
  /// Era basura: se sacó del río.
  collected,

  /// Era parte del río (pez, hoja, ave): se va nadando, sin castigo.
  letItPass,

  /// La partida ya terminó.
  ignored,
}

/// Partida del Limpiador de Ríos. El río tiene [slotCount] lugares; lo que se
/// toca se va y llega lo siguiente de la lista del contenido. Sin vidas ni
/// tiempo: la basura que no se toca sigue dando vueltas hasta que alguien la
/// saca. El movimiento es solo de la pantalla (y se apaga con "reducir
/// movimiento"); aquí está lo que cuenta.
final class RiverCleanerPlay {
  RiverCleanerPlay._({
    required this.config,
    required List<RiverItem> slots,
    required this.nextItem,
    required this.collected,
    required this.passed,
  }) : slots = List.unmodifiable(slots);

  factory RiverCleanerPlay.start(
    RiverCleanerConfig config, {
    int slotCount = 6,
  }) {
    final items = config.items;
    return RiverCleanerPlay._(
      config: config,
      slots: [
        for (var index = 0; index < slotCount; index++)
          items[index % items.length],
      ],
      nextItem: slotCount % items.length,
      collected: 0,
      passed: 0,
    );
  }

  final RiverCleanerConfig config;

  /// Lo que hay ahora en cada lugar del río.
  final List<RiverItem> slots;

  /// Índice en `config.items` de lo próximo que llega.
  final int nextItem;
  final int collected;

  /// Animales y hojas que se dejaron pasar al tocarlos.
  final int passed;

  int get goal => config.goal;
  bool get isComplete => collected >= goal;

  (RiverCleanerPlay, CleanerTapResult) tap(int slot) {
    if (isComplete) return (this, CleanerTapResult.ignored);
    final item = slots[slot];
    final items = config.items;
    final next = RiverCleanerPlay._(
      config: config,
      slots: [...slots]..[slot] = items[nextItem],
      nextItem: (nextItem + 1) % items.length,
      collected: collected + (item.isTrash ? 1 : 0),
      passed: passed + (item.isTrash ? 0 : 1),
    );
    return (
      next,
      item.isTrash ? CleanerTapResult.collected : CleanerTapResult.letItPass,
    );
  }
}
