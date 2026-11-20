import 'game.dart';
import 'grid_cell.dart';

enum MazeTile { open, wall, block, start, goal }

enum MazeDirection {
  up(-1, 0, 'arriba'),
  down(1, 0, 'abajo'),
  left(0, -1, 'a la izquierda'),
  right(0, 1, 'a la derecha');

  const MazeDirection(this.rows, this.columns, this.label);

  final int rows;
  final int columns;
  final String label;
}

enum MazeMoveResult {
  moved,

  /// Había una alcantarilla tapada: se limpió y ahora se puede pasar.
  cleared,

  /// Muro o borde: el agua no pasa por ahí.
  blocked,

  /// El agua llegó al río.
  reachedGoal,
}

/// Partida del laberinto del agua: la gota baja desde la lluvia hasta el río.
/// Las alcantarillas tapadas (`T`) se limpian tocándolas, y solo entonces
/// el agua pasa (C3: si se tapan, el agua se queda en la calle).
final class MazePlay {
  MazePlay._({
    required this.config,
    required this.tiles,
    required this.position,
    required Set<GridCell> cleared,
    required List<GridCell> trail,
  }) : cleared = Set.unmodifiable(cleared),
       trail = List.unmodifiable(trail);

  factory MazePlay.start(MazeConfig config) {
    final tiles = [
      for (final row in config.rows)
        List<MazeTile>.unmodifiable([
          for (final symbol in lettersOf(row)) _tileOf(symbol),
        ]),
    ];
    GridCell? start;
    for (var row = 0; row < tiles.length && start == null; row++) {
      final column = tiles[row].indexOf(MazeTile.start);
      if (column >= 0) start = GridCell(row, column);
    }
    if (start == null) throw ArgumentError('El laberinto no tiene inicio (S)');
    return MazePlay._(
      config: config,
      tiles: List.unmodifiable(tiles),
      position: start,
      cleared: const {},
      trail: [start],
    );
  }

  static MazeTile _tileOf(String symbol) => switch (symbol) {
    '#' => MazeTile.wall,
    'T' => MazeTile.block,
    'S' => MazeTile.start,
    'G' => MazeTile.goal,
    _ => MazeTile.open,
  };

  final MazeConfig config;
  final List<List<MazeTile>> tiles;
  final GridCell position;

  /// Alcantarillas ya destapadas.
  final Set<GridCell> cleared;

  /// Camino del agua, para dibujarlo.
  final List<GridCell> trail;

  int get rows => tiles.length;
  int get columns => tiles.first.length;
  int get moves => trail.length - 1;
  bool get isComplete => tileAt(position) == MazeTile.goal;

  MazeTile tileAt(GridCell cell) {
    if (cell.row < 0 ||
        cell.row >= rows ||
        cell.column < 0 ||
        cell.column >= columns) {
      return MazeTile.wall;
    }
    final tile = tiles[cell.row][cell.column];
    return tile == MazeTile.block && cleared.contains(cell)
        ? MazeTile.open
        : tile;
  }

  (MazePlay, MazeMoveResult) move(MazeDirection direction) =>
      moveTo(position.offset(direction.rows, direction.columns));

  /// Mueve a una celda vecina (tocarla en la cuadrícula hace lo mismo que la
  /// flecha).
  (MazePlay, MazeMoveResult) moveTo(GridCell target) {
    if (isComplete || !target.isAdjacentTo(position)) {
      return (this, MazeMoveResult.blocked);
    }
    switch (tileAt(target)) {
      case MazeTile.wall:
        return (this, MazeMoveResult.blocked);
      case MazeTile.block:
        return (_copy(cleared: {...cleared, target}), MazeMoveResult.cleared);
      case MazeTile.goal:
        return (
          _copy(position: target, trail: [...trail, target]),
          MazeMoveResult.reachedGoal,
        );
      case MazeTile.open || MazeTile.start:
        return (
          _copy(position: target, trail: [...trail, target]),
          MazeMoveResult.moved,
        );
    }
  }

  MazePlay _copy({
    GridCell? position,
    Set<GridCell>? cleared,
    List<GridCell>? trail,
  }) => MazePlay._(
    config: config,
    tiles: tiles,
    position: position ?? this.position,
    cleared: cleared ?? this.cleared,
    trail: trail ?? this.trail,
  );
}
