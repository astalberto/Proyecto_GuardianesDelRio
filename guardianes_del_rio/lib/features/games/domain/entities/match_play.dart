import 'game.dart';

enum MatchResult {
  /// Se marcó un lado; falta el otro.
  waiting,

  /// Las dos mitades son pareja.
  matched,

  /// No son pareja: se suelta la selección para intentar otra vez.
  notAPair,

  /// Esa mitad ya estaba unida.
  ignored,
}

/// Partida de "Une con líneas": se toca un concepto y su descripción, en
/// cualquier orden.
final class MatchPlay {
  MatchPlay._({
    required this.config,
    required this.rightOrder,
    required Map<int, int> matched,
    this.selectedLeft,
    this.selectedRight,
  }) : matched = Map.unmodifiable(matched);

  /// La columna derecha va corrida un lugar, para que ninguna descripción
  /// quede frente a su concepto (es determinista: igual en todos los tests).
  factory MatchPlay.start(MatchConfig config) {
    final count = config.pairs.length;
    return MatchPlay._(
      config: config,
      rightOrder: List.unmodifiable([
        for (var index = 0; index < count; index++) (index + 1) % count,
      ]),
      matched: const {},
    );
  }

  final MatchConfig config;

  /// Fila de la columna derecha → índice de la pareja cuya descripción va ahí.
  final List<int> rightOrder;

  /// Pareja de la izquierda → pareja de la derecha, ya unidas (siempre
  /// iguales: solo se guardan los aciertos).
  final Map<int, int> matched;
  final int? selectedLeft;
  final int? selectedRight;

  List<MatchPair> get pairs => config.pairs;
  bool get isComplete => matched.length == pairs.length;
  bool isMatched(int pairIndex) => matched.containsKey(pairIndex);

  /// [pairIndex] es el índice de la pareja (no la fila en pantalla).
  (MatchPlay, MatchResult) tapLeft(int pairIndex) {
    if (isMatched(pairIndex)) return (this, MatchResult.ignored);
    return _resolve(left: pairIndex, right: selectedRight);
  }

  /// [pairIndex] es el índice de la pareja cuya descripción se tocó.
  (MatchPlay, MatchResult) tapRight(int pairIndex) {
    if (isMatched(pairIndex)) return (this, MatchResult.ignored);
    return _resolve(left: selectedLeft, right: pairIndex);
  }

  (MatchPlay, MatchResult) _resolve({int? left, int? right}) {
    if (left == null || right == null) {
      return (
        MatchPlay._(
          config: config,
          rightOrder: rightOrder,
          matched: matched,
          selectedLeft: left,
          selectedRight: right,
        ),
        MatchResult.waiting,
      );
    }
    final isPair = left == right;
    return (
      MatchPlay._(
        config: config,
        rightOrder: rightOrder,
        matched: isPair ? {...matched, left: right} : matched,
      ),
      isPair ? MatchResult.matched : MatchResult.notAPair,
    );
  }
}
