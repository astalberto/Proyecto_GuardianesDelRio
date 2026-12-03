/// Una celda de una cuadrícula de juego (sopa de letras, crucigrama,
/// laberinto). La fila 0 es la de arriba.
final class GridCell {
  const GridCell(this.row, this.column);

  final int row;
  final int column;

  GridCell offset(int rows, int columns) =>
      GridCell(row + rows, column + columns);

  bool isAdjacentTo(GridCell other) =>
      (row - other.row).abs() + (column - other.column).abs() == 1;

  @override
  bool operator ==(Object other) =>
      other is GridCell && other.row == row && other.column == column;

  @override
  int get hashCode => Object.hash(row, column);

  @override
  String toString() => 'GridCell($row, $column)';
}

/// Mayúsculas sin tildes ni espacios, para comparar lo que escribe la
/// persona con la respuesta: "vegetación" = "VEGETACION". La Ñ se conserva: es otra
/// letra.
String foldLetters(String text) {
  final buffer = StringBuffer();
  for (final rune in text.toUpperCase().runes) {
    final letter = String.fromCharCode(rune);
    if (letter.trim().isEmpty || letter == '-') continue;
    buffer.write(_withoutAccent[letter] ?? letter);
  }
  return buffer.toString();
}

const _withoutAccent = {
  'Á': 'A',
  'É': 'E',
  'Í': 'I',
  'Ó': 'O',
  'Ú': 'U',
  'Ü': 'U',
};

/// Las letras de un texto, una por elemento (las tildes no se separan).
List<String> lettersOf(String text) => [
  for (final rune in text.runes) String.fromCharCode(rune),
];
