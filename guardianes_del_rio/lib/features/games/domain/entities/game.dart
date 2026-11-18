import '../../../../core/domain/entities/zone.dart';

/// Minijuego jugable (DATA_MODEL.md, Game). La mecánica vive en el código de
/// la app; [config] trae los datos del nivel (palabras, grilla, pistas…), así
/// que se agregan niveles sin republicar (RNF-09).
///
/// La `pointsRule` no llega al cliente: los puntos los calcula el backend al
/// procesar `game_completed`.
final class Game {
  const Game({
    required this.id,
    required this.title,
    required this.description,
    required this.config,
    this.zone,
  });

  final String id;
  final String title;

  /// Una frase corta que explica el reto (nivel 1 de lectura).
  final String description;
  final GameConfig config;
  final Zone? zone;
}

/// Datos de cada tipo de juego. El tipo de juego es la variante de config.
sealed class GameConfig {
  const GameConfig();
}

/// Trivia con las preguntas de una lección (`lessons/{lessonId}/questions`).
/// Al terminar emite `quiz_completed` con `refId` = [lessonId].
final class TriviaConfig extends GameConfig {
  const TriviaConfig({required this.lessonId});

  final String lessonId;
}

final class WordSearchConfig extends GameConfig {
  WordSearchConfig({required List<String> words, required List<String> grid})
    : words = List.unmodifiable(words),
      grid = List.unmodifiable(grid),
      assert(words.isNotEmpty && grid.isNotEmpty),
      assert(
        grid.every((row) => row.length == grid.first.length),
        'Todas las filas de la grilla miden lo mismo',
      );

  /// Palabras a encontrar, en mayúsculas y con tildes (como en el periódico).
  final List<String> words;

  /// Filas de la grilla, de arriba hacia abajo.
  final List<String> grid;
}

enum CrosswordDirection { horizontal, vertical }

final class CrosswordClue {
  const CrosswordClue({
    required this.direction,
    required this.clue,
    required this.answer,
  });

  final CrosswordDirection direction;
  final String clue;
  final String answer;
}

final class CrosswordConfig extends GameConfig {
  CrosswordConfig(List<CrosswordClue> clues)
    : clues = List.unmodifiable(clues),
      assert(clues.isNotEmpty);

  final List<CrosswordClue> clues;
}
