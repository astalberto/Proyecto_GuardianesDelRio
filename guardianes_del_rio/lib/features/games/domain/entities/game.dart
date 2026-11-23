import '../../../../core/domain/entities/zone.dart';

/// Página de juegos: la de una zona del periódico (`A5`, `B4`, `C7`) o la de
/// los juegos propios de la app (`GDR`), con varias actividades (ADR-0018,
/// ADR-0024). La mecánica vive en el código de la app y los datos en el
/// contenido, así que se agregan niveles sin republicar (RNF-09).
///
/// Las reglas de puntos no llegan al cliente: las aplica el backend al procesar
/// `game_completed`.
final class Game {
  Game({
    required this.id,
    required this.title,
    required List<GameActivity> activities,
    this.zone,
    this.featured = false,
    this.closingPhrase,
  }) : activities = List.unmodifiable(activities),
       assert(zone != null || featured, 'Sin zona, el juego va destacado');

  final String id;

  /// Zona del periódico; `null` en los juegos propios de la app, que son de
  /// todo el río.
  final Zone? zone;
  final String title;
  final List<GameActivity> activities;

  /// Va arriba en la Zona de juegos, en la tarjeta héroe (estándar §9).
  final bool featured;
  final String? closingPhrase;

  /// Lo que se ofrece en la Zona de juegos: primero lo que ya se puede jugar.
  List<GameActivity> get hubActivities {
    final listed = activities.where((activity) => activity.showsInHub);
    return [
      ...listed.where((activity) => activity.isPlayable),
      ...listed.where((activity) => !activity.isPlayable),
    ];
  }

  /// La actividad [activityId] de esta página, o `null` si no existe.
  GameActivity? activity(String activityId) {
    for (final activity in activities) {
      if (activity.id == activityId) return activity;
    }
    return null;
  }

  /// El juego al que pertenece una actividad: `A5-wordsearch` → `A5`
  /// (ADR-0017; los IDs de juego no llevan `-`).
  static String idOfActivity(String activityId) => activityId.split('-').first;
}

/// Tipos de actividad. [isGame] es `false` para las piezas que se leen: no se
/// ofrecen como juegos.
enum GameActivityType {
  quiz('quiz', 'Trivia'),
  trueFalse('true_false', 'Verdadero o falso'),
  wordSearch('word_search', 'Sopa de letras'),
  crossword('crossword', 'Crucigrama'),
  openQuestions('open_questions', 'Detective'),
  maze('maze', 'Laberinto'),
  spotTheErrors('spot_the_errors', 'Encuentra los errores'),
  matchLines('match_lines', 'Une con líneas'),
  visualChallenge('visual_challenge', 'Reto visual'),
  riverCleaner('river_cleaner', 'Minijuego'),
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

/// Dificultad que muestra la tarjeta (captura de Zona de juegos).
enum GameDifficulty {
  easy('easy', 'Fácil'),
  medium('medium', 'Media');

  const GameDifficulty(this.id, this.label);

  final String id;
  final String label;

  /// `null` si el contenido no la trae o no se reconoce.
  static GameDifficulty? fromId(String? id) {
    for (final difficulty in values) {
      if (difficulty.id == id) return difficulty;
    }
    return null;
  }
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
    this.difficulty,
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
  final GameDifficulty? difficulty;

  /// En el periódico depende de una ilustración. Se juega con la adaptación
  /// del contenido (ADR-0024); sin ella, sigue como "Próximamente".
  final bool requiresImage;

  /// Tema delicado: no se muestra en el nivel 1 de lectura (plan §2.2).
  final bool sensitive;

  /// Datos para jugarla; `null` si el contenido no los trae.
  final GameConfig? config;

  bool get isPlayable => config != null;

  bool get showsInHub => type.isGame && !sensitive;
}

/// Datos de cada mecánica de juego. Solo contenido: el estado de una partida
/// vive en las clases `…Play` de esta misma carpeta.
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

/// El periódico trae las pistas y las respuestas, sin la cuadrícula: la arma
/// `CrosswordLayout`.
final class CrosswordConfig extends GameConfig {
  CrosswordConfig(List<CrosswordClue> clues)
    : clues = List.unmodifiable(clues),
      assert(clues.isNotEmpty);

  final List<CrosswordClue> clues;
}

/// Cómo se juega una ronda de [ChoiceRoundsConfig].
enum ChoiceMode {
  /// Encontrar todas las opciones correctas; las otras dan una pista amable.
  find('find'),

  /// Tocar cada opción para darle color: todas valen.
  color('color'),

  /// Elegir una opción: todas valen (reflexión, sin respuesta incorrecta).
  choose('choose');

  const ChoiceMode(this.id);

  final String id;

  static ChoiceMode fromId(String id) => values.firstWhere(
    (mode) => mode.id == id,
    orElse: () => throw ArgumentError.value(id, 'id', 'Modo desconocido'),
  );
}

final class ChoiceOption {
  const ChoiceOption({
    required this.text,
    required this.correct,
    this.iconName,
  });

  final String text;
  final bool correct;

  /// Nombre del ícono en el contenido (`trash`, `tree`…); la UI lo traduce.
  final String? iconName;
}

final class ChoiceRound {
  ChoiceRound({
    required this.prompt,
    required this.mode,
    required List<ChoiceOption> options,
    this.title,
    this.explanation,
  }) : options = List.unmodifiable(options),
       assert(options.length >= 2),
       assert(options.any((option) => option.correct));

  final String? title;
  final String prompt;
  final ChoiceMode mode;
  final List<ChoiceOption> options;

  /// Se muestra al terminar la ronda: el dato del periódico detrás del reto.
  final String? explanation;

  /// Cuántas opciones hay que tocar para terminar la ronda.
  int get target => switch (mode) {
    ChoiceMode.find => options.where((option) => option.correct).length,
    ChoiceMode.color => options.length,
    ChoiceMode.choose => 1,
  };
}

/// Rondas de elegir: el detective del río, encuentra los errores y el reto
/// visual, adaptados sin la ilustración del periódico (ADR-0024).
final class ChoiceRoundsConfig extends GameConfig {
  ChoiceRoundsConfig(List<ChoiceRound> rounds)
    : rounds = List.unmodifiable(rounds),
      assert(rounds.isNotEmpty);

  final List<ChoiceRound> rounds;
}

final class MatchPair {
  const MatchPair({required this.left, required this.right, this.iconName});

  final String left;
  final String right;
  final String? iconName;
}

/// Une con líneas: cada concepto con su descripción.
final class MatchConfig extends GameConfig {
  MatchConfig(List<MatchPair> pairs, {this.explanation})
    : pairs = List.unmodifiable(pairs),
      assert(pairs.length >= 2);

  final List<MatchPair> pairs;
  final String? explanation;
}

/// Laberinto del agua: filas con `S` (inicio), `G` (meta), `#` (muro), `T`
/// (alcantarilla tapada con basura, que hay que limpiar para pasar) y `.`.
final class MazeConfig extends GameConfig {
  MazeConfig({
    required List<String> rows,
    required this.startLabel,
    required this.goalLabel,
    required this.blockLabel,
    this.explanation,
  }) : rows = List.unmodifiable(rows),
       assert(rows.isNotEmpty),
       assert(rows.every((row) => row.length == rows.first.length));

  final List<String> rows;
  final String startLabel;
  final String goalLabel;
  final String blockLabel;
  final String? explanation;
}

final class RiverItem {
  const RiverItem({required this.name, required this.isTrash, this.iconName});

  final String name;
  final bool isTrash;
  final String? iconName;
}

/// Limpiador de Ríos (wireframe, estándar §13): la basura baja por el río y
/// se toca para sacarla; los animales y las hojas se dejan pasar.
final class RiverCleanerConfig extends GameConfig {
  RiverCleanerConfig({
    required this.goal,
    required List<RiverItem> items,
    this.explanation,
  }) : items = List.unmodifiable(items),
       assert(goal > 0),
       assert(items.any((item) => item.isTrash)),
       assert(items.any((item) => !item.isTrash));

  /// Basura que hay que sacar para terminar.
  final int goal;

  /// Lo que baja por el río, en el orden en que aparece (se repite).
  final List<RiverItem> items;
  final String? explanation;
}
