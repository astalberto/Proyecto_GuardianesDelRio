import 'game.dart';
import 'grid_cell.dart';

/// Una respuesta colocada en la cuadrícula.
final class CrosswordEntry {
  CrosswordEntry({
    required this.clue,
    required this.start,
    required this.number,
  }) : answer = foldLetters(clue.answer);

  final CrosswordClue clue;
  final GridCell start;

  /// Número que se ve en la cuadrícula y en la lista de pistas.
  final int number;

  /// Respuesta en mayúsculas y sin tildes.
  final String answer;

  CrosswordDirection get direction => clue.direction;

  List<GridCell> get cells => [
    for (var index = 0; index < answer.length; index++)
      direction == CrosswordDirection.horizontal
          ? start.offset(0, index)
          : start.offset(index, 0),
  ];
}

/// Cuadrícula armada desde las pistas. El periódico trae las pistas y las
/// respuestas, pero no dónde va cada una: se busca la disposición más
/// compacta en la que todas se cruzan, respetando la dirección de cada pista y
/// sin palabras pegadas que formen otras.
final class CrosswordLayout {
  CrosswordLayout._(this.entries, this.rows, this.columns);

  /// [maxColumns] mantiene la cuadrícula legible a 360 de ancho. Si las
  /// respuestas no se pueden cruzar, cada una va en su propia fila.
  factory CrosswordLayout.build(
    List<CrosswordClue> clues, {
    int maxColumns = 12,
  }) {
    final placed = _search(clues, maxColumns) ?? _stacked(clues);
    return _numbered(clues, placed);
  }

  /// En el orden de las pistas del contenido.
  final List<CrosswordEntry> entries;
  final int rows;
  final int columns;

  /// Letra de la solución en [cell], o `null` si la celda va vacía.
  String? letterAt(GridCell cell) {
    for (final entry in entries) {
      final index = entry.cells.indexOf(cell);
      if (index >= 0) return entry.answer[index];
    }
    return null;
  }

  /// Número que va en la esquina de [cell], si allí empieza una respuesta.
  int? numberAt(GridCell cell) {
    for (final entry in entries) {
      if (entry.start == cell) return entry.number;
    }
    return null;
  }

  static CrosswordLayout _numbered(
    List<CrosswordClue> clues,
    Map<int, GridCell> starts,
  ) {
    final minRow = starts.values.map((cell) => cell.row).reduce(_min);
    final minColumn = starts.values.map((cell) => cell.column).reduce(_min);
    final shifted = {
      for (final MapEntry(:key, :value) in starts.entries)
        key: value.offset(-minRow, -minColumn),
    };
    // Se numera en orden de lectura: de arriba abajo y de izquierda a derecha.
    final ordered = shifted.values.toSet().toList()
      ..sort((a, b) => a.row != b.row ? a.row - b.row : a.column - b.column);
    final entries = [
      for (var index = 0; index < clues.length; index++)
        CrosswordEntry(
          clue: clues[index],
          start: shifted[index]!,
          number: ordered.indexOf(shifted[index]!) + 1,
        ),
    ];
    var rows = 0;
    var columns = 0;
    for (final entry in entries) {
      for (final cell in entry.cells) {
        if (cell.row + 1 > rows) rows = cell.row + 1;
        if (cell.column + 1 > columns) columns = cell.column + 1;
      }
    }
    return CrosswordLayout._(List.unmodifiable(entries), rows, columns);
  }

  static int _min(int a, int b) => a < b ? a : b;

  static Map<int, GridCell> _stacked(List<CrosswordClue> clues) => {
    for (var index = 0; index < clues.length; index++)
      index: GridCell(index * 2, 0),
  };

  /// Búsqueda con vuelta atrás: la más larga primero y cada una cruzando lo ya
  /// colocado. Con 6 a 8 pistas es instantánea.
  static Map<int, GridCell>? _search(
    List<CrosswordClue> clues,
    int maxColumns,
  ) {
    final answers = [for (final clue in clues) foldLetters(clue.answer)];
    final order = List.generate(clues.length, (index) => index)
      ..sort((a, b) => answers[b].length - answers[a].length);
    Map<int, GridCell>? best;
    (int, int)? bestScore;

    void place(int depth, _Board board, Map<int, GridCell> starts) {
      if (depth == order.length) {
        final (height, width) = board.size;
        if (width > maxColumns) return;
        final score = (height * width, height > width ? height : width);
        if (bestScore == null ||
            score.$1 < bestScore!.$1 ||
            (score.$1 == bestScore!.$1 && score.$2 < bestScore!.$2)) {
          bestScore = score;
          best = Map.of(starts);
        }
        return;
      }
      final index = order[depth];
      final answer = answers[index];
      final direction = clues[index].direction;
      for (final start in board.crossings(answer, direction)) {
        if (!board.fits(answer, direction, start)) continue;
        place(depth + 1, board.plus(answer, direction, start), {
          ...starts,
          index: start,
        });
      }
    }

    final first = order.first;
    place(
      1,
      const _Board({})
          .plus(answers[first], clues[first].direction, const GridCell(0, 0)),
      {first: const GridCell(0, 0)},
    );
    return best;
  }
}

/// Letras ya colocadas durante la búsqueda, con la dirección de cada una.
final class _Board {
  const _Board(this.cells);

  final Map<GridCell, (String, CrosswordDirection?)> cells;

  (int, int) get size {
    final rows = cells.keys.map((cell) => cell.row);
    final columns = cells.keys.map((cell) => cell.column);
    return (
      rows.reduce((a, b) => a > b ? a : b) -
          rows.reduce((a, b) => a < b ? a : b) +
          1,
      columns.reduce((a, b) => a > b ? a : b) -
          columns.reduce((a, b) => a < b ? a : b) +
          1,
    );
  }

  static (int, int) _step(CrosswordDirection direction) =>
      direction == CrosswordDirection.horizontal ? (0, 1) : (1, 0);

  /// Inicios posibles: cada letra común con una ya colocada.
  Set<GridCell> crossings(String answer, CrosswordDirection direction) {
    final (stepRow, stepColumn) = _step(direction);
    return {
      for (final MapEntry(key: cell, value: (letter, _)) in cells.entries)
        for (var index = 0; index < answer.length; index++)
          if (answer[index] == letter)
            cell.offset(-stepRow * index, -stepColumn * index),
    };
  }

  /// Cabe si cruza al menos una letra igual, no pisa una palabra en la misma
  /// dirección y no queda pegada a otra fuera de los cruces.
  bool fits(String answer, CrosswordDirection direction, GridCell start) {
    final (stepRow, stepColumn) = _step(direction);
    if (cells.containsKey(start.offset(-stepRow, -stepColumn)) ||
        cells.containsKey(
          start.offset(stepRow * answer.length, stepColumn * answer.length),
        )) {
      return false;
    }
    var crossings = 0;
    for (var index = 0; index < answer.length; index++) {
      final cell = start.offset(stepRow * index, stepColumn * index);
      final existing = cells[cell];
      if (existing != null) {
        if (existing.$1 != answer[index] || existing.$2 == direction) {
          return false;
        }
        crossings++;
      } else if (cells.containsKey(cell.offset(stepColumn, stepRow)) ||
          cells.containsKey(cell.offset(-stepColumn, -stepRow))) {
        return false;
      }
    }
    return crossings > 0;
  }

  _Board plus(String answer, CrosswordDirection direction, GridCell start) {
    final (stepRow, stepColumn) = _step(direction);
    final next = Map.of(cells);
    for (var index = 0; index < answer.length; index++) {
      final cell = start.offset(stepRow * index, stepColumn * index);
      // Una celda de cruce ya no tiene una sola dirección.
      next[cell] = (answer[index], cells.containsKey(cell) ? null : direction);
    }
    return _Board(next);
  }
}

enum CrosswordAnswerResult { correct, wrongLength, incorrect, alreadySolved }

/// Partida de crucigrama: se responde una pista a la vez.
final class CrosswordPlay {
  CrosswordPlay._(this.layout, Set<int> solved)
    : solved = Set.unmodifiable(solved);

  factory CrosswordPlay.start(CrosswordConfig config) =>
      CrosswordPlay._(CrosswordLayout.build(config.clues), const {});

  final CrosswordLayout layout;

  /// Índices de [CrosswordLayout.entries] ya resueltos.
  final Set<int> solved;

  bool get isComplete => solved.length == layout.entries.length;

  (CrosswordPlay, CrosswordAnswerResult) answer(int entryIndex, String text) {
    if (solved.contains(entryIndex)) {
      return (this, CrosswordAnswerResult.alreadySolved);
    }
    final expected = layout.entries[entryIndex].answer;
    final given = foldLetters(text);
    if (given.length != expected.length) {
      return (this, CrosswordAnswerResult.wrongLength);
    }
    if (given != expected) return (this, CrosswordAnswerResult.incorrect);
    return (
      CrosswordPlay._(layout, {...solved, entryIndex}),
      CrosswordAnswerResult.correct,
    );
  }

  /// Letras que ya se ven en la cuadrícula: la de cada celda resuelta.
  String? visibleLetter(GridCell cell) {
    for (final index in solved) {
      final entry = layout.entries[index];
      final position = entry.cells.indexOf(cell);
      if (position >= 0) return entry.answer[position];
    }
    return null;
  }

  /// Pista de [entryIndex]: las letras que dejan ver las respuestas que la
  /// cruzan (`null` donde todavía no hay letra).
  List<String?> knownLetters(int entryIndex) => [
    for (final cell in layout.entries[entryIndex].cells) visibleLetter(cell),
  ];
}
