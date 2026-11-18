import '../../../../core/domain/entities/zone.dart';

/// Página de juegos de una zona del periódico (`A5`, `B4`, `C7`): un documento
/// con varias actividades (ADR-0018). La mecánica vive en el código de la app y
/// los datos en el contenido, así que se agregan niveles sin republicar
/// (RNF-09).
///
/// Las reglas de puntos no llegan al cliente: las aplica el backend al procesar
/// `game_completed`.
final class Game {
  Game({
    required this.id,
    required this.zone,
    required this.title,
    required List<GameActivity> activities,
    this.closingPhrase,
  }) : activities = List.unmodifiable(activities);

  final String id;
  final Zone zone;
  final String title;
  final List<GameActivity> activities;
  final String? closingPhrase;

  /// Lo que se ofrece en la Zona de juegos: primero lo que ya se puede jugar.
  List<GameActivity> get hubActivities {
    final listed = activities.where((activity) => activity.showsInHub);
    return [
      ...listed.where((activity) => activity.isPlayable),
      ...listed.where((activity) => !activity.isPlayable),
    ];
  }
}

/// Tipos de actividad del periódico. [isGame] es `false` para las piezas que se
/// leen: no se ofrecen como juegos.
enum GameActivityType {
  quiz('quiz', 'Trivia'),
  trueFalse('true_false', 'Verdadero o falso'),
  wordSearch('word_search', 'Sopa de letras'),
  crossword('crossword', 'Crucigrama'),
  openQuestions('open_questions', 'Preguntas abiertas'),
  maze('maze', 'Laberinto'),
  spotTheErrors('spot_the_errors', 'Encuentra los errores'),
  matchLines('match_lines', 'Une con líneas'),
  visualChallenge('visual_challenge', 'Reto visual'),
  comic('comic', 'Historieta', isGame: false),
  story('story', 'Relato', isGame: false),
  joke('joke', 'Chiste', isGame: false),
  funFact('fun_fact', 'Dato curioso', isGame: false);

  const GameActivityType(this.id, this.label, {this.isGame = true});

  /// Valor de `type` en el contenido.
  final String id;
  final String label;
  final bool isGame;

  /// Lanza [ArgumentError] si el tipo no existe.
  static GameActivityType fromId(String id) => values.firstWhere(
    (type) => type.id == id,
    orElse: () => throw ArgumentError.value(id, 'id', 'Actividad desconocida'),
  );
}

/// Una actividad de la página. Su [id] ya lleva el prefijo del juego
/// (`A5-wordsearch`) y es el `refId` de `game_completed` (ADR-0017).
final class GameActivity {
  const GameActivity({
    required this.id,
    required this.type,
    required this.title,
    this.description,
    this.subtitle,
    this.instructions,
    this.requiresImage = false,
    this.sensitive = false,
    this.config,
  });

  final String id;
  final GameActivityType type;
  final String title;

  /// Una frase corta que explica el reto (nivel 1 de lectura).
  final String? description;
  final String? subtitle;
  final String? instructions;

  /// Depende de una ilustración del periódico: hay que adaptarla para jugarla.
  final bool requiresImage;

  /// Tema delicado: no se muestra en el nivel 1 de lectura (plan §2.2).
  final bool sensitive;

  /// Datos para jugarla; `null` si la app todavía no los usa.
  final GameConfig? config;

  /// Por ahora solo las trivias se pueden jugar.
  bool get isPlayable => config is TriviaConfig;

  bool get showsInHub => type.isGame && !sensitive;
}

/// Datos de cada mecánica de juego.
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
