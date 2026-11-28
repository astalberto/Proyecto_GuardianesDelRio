import 'dart:math' as math;

import 'game.dart';
import 'grid_cell.dart';

enum WordSearchResult {
  /// La línea forma una palabra que faltaba.
  found,

  /// La palabra ya estaba encontrada.
  alreadyFound,

  /// La línea no forma ninguna palabra de la lista.
  notAWord,
}

final class WordSearchMove {
  const WordSearchMove(this.play, this.result, {this.word});

  final WordSearchPlay play;
  final WordSearchResult result;
  final String? word;
}

/// Partida de sopa de letras con la grilla del periódico. Las palabras van en
/// las 8 direcciones, al derecho o al revés.
final class WordSearchPlay {
  WordSearchPlay._({
    required this.letters,
    required this.words,
    required Map<String, List<GridCell>> found,
  }) : found = Map.unmodifiable(found);

  factory WordSearchPlay.start(WordSearchConfig config) => WordSearchPlay._(
    letters: List.unmodifiable([
      for (final row in config.grid) List<String>.unmodifiable(lettersOf(row)),
    ]),
    words: config.words,
    found: const {},
  );

  final List<List<String>> letters;
  final List<String> words;

  /// Palabra encontrada → sus celdas, en el orden en que se marcaron.
  final Map<String, List<GridCell>> found;

  int get rows => letters.length;
  int get columns => letters.first.length;
  bool get isComplete => found.length == words.length;

  bool contains(GridCell cell) =>
      cell.row >= 0 &&
      cell.row < rows &&
      cell.column >= 0 &&
      cell.column < columns;

  /// Celdas de [start] a [end] si están en línea recta (horizontal, vertical o
  /// diagonal); `null` si no.
  static List<GridCell>? line(GridCell start, GridCell end) {
    final rows = end.row - start.row;
    final columns = end.column - start.column;
    if (rows != 0 && columns != 0 && rows.abs() != columns.abs()) return null;
    final length = math.max(rows.abs(), columns.abs());
    return [
      for (var step = 0; step <= length; step++)
        start.offset(rows.sign * step, columns.sign * step),
    ];
  }

  /// Para el gesto de arrastrar: endereza la línea hacia la más cercana de las
  /// 8 direcciones, sin salirse de la grilla.
  List<GridCell> snapLine(GridCell start, GridCell end) {
    final rows = end.row - start.row;
    final columns = end.column - start.column;
    if (rows == 0 && columns == 0) return [start];
    final octant = (math.atan2(rows, columns) / (math.pi / 4)).round() % 8;
    final (stepRow, stepColumn) = _directions[octant];
    var length = stepRow != 0 && stepColumn != 0
        ? ((rows.abs() + columns.abs()) / 2).round()
        : math.max(rows.abs(), columns.abs());
    while (length > 0 &&
        !contains(start.offset(stepRow * length, stepColumn * length))) {
      length--;
    }
    return [
      for (var step = 0; step <= length; step++)
        start.offset(stepRow * step, stepColumn * step),
    ];
  }

  // Octantes de atan2(filas, columnas): 0 = derecha, 2 = abajo, 4 = izquierda.
  static const _directions = [
    (0, 1),
    (1, 1),
    (1, 0),
    (1, -1),
    (0, -1),
    (-1, -1),
    (-1, 0),
    (-1, 1),
  ];

  /// Marca la línea de [start] a [end].
  WordSearchMove select(GridCell start, GridCell end) {
    final cells = line(start, end);
    if (cells == null || cells.length < 2 || !cells.every(contains)) {
      return WordSearchMove(this, WordSearchResult.notAWord);
    }
    final spelled = foldLetters(
      cells.map((cell) => letters[cell.row][cell.column]).join(),
    );
    final reversed = String.fromCharCodes(spelled.runes.toList().reversed);
    for (final word in words) {
      final target = foldLetters(word);
      if (target != spelled && target != reversed) continue;
      if (found.containsKey(word)) {
        return WordSearchMove(this, WordSearchResult.alreadyFound, word: word);
      }
      return WordSearchMove(
        WordSearchPlay._(
          letters: letters,
          words: words,
          found: {...found, word: List.unmodifiable(cells)},
        ),
        WordSearchResult.found,
        word: word,
      );
    }
    return WordSearchMove(this, WordSearchResult.notAWord);
  }

  /// Celdas de todas las palabras encontradas.
  Set<GridCell> get foundCells => {for (final cells in found.values) ...cells};

  /// Pista: la primera letra de una palabra que falta, o `null` si no queda
  /// ninguna.
  GridCell? hint() {
    for (final word in words) {
      if (found.containsKey(word)) continue;
      final target = foldLetters(word);
      for (var row = 0; row < rows; row++) {
        for (var column = 0; column < columns; column++) {
          final start = GridCell(row, column);
          for (final (stepRow, stepColumn) in _directions) {
            final end = start.offset(
              stepRow * (target.length - 1),
              stepColumn * (target.length - 1),
            );
            if (!contains(end)) continue;
            final cells = line(start, end)!;
            final spelled = foldLetters(
              cells.map((cell) => letters[cell.row][cell.column]).join(),
            );
            if (spelled == target) return start;
          }
        }
      }
    }
    return null;
  }
}
