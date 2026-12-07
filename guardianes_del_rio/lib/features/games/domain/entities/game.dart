import '../../../../core/domain/entities/zone.dart';

/// Página de juegos: la de una zona del periódico (`A5`, `B4`, `C7`) o la de
/// los retos propios de la app (`GDR`), con varias actividades (ADR-0018,
/// ADR-0024, ADR-0028). La mecánica vive en el código de la app y los datos en
/// el contenido, así que se agregan niveles sin republicar (RNF-09).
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

  /// Va arriba en los Retos, en la tarjeta héroe (estándar §9).
  final bool featured;
  final String? closingPhrase;

  /// Lo que se ofrece en los Retos: los juegos que se pueden jugar. El
  /// exportador rechaza una actividad que la app no sabe jugar (ADR-0028).
  List<GameActivity> get hubActivities => [
    for (final activity in activities)
      if (activity.showsInHub && activity.isPlayable) activity,
  ];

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
  trueFalse('true_false', 'Trivia'),
  wordSearch('word_search', 'Sopa de letras'),
  crossword('crossword', 'Crucigrama'),
  riverCleaner('river_cleaner', 'Minijuego'),
  reportCheck('report_check', 'Situaciones'),
  mythOrFact('myth_or_fact', 'Mitos'),
  estimate('estimate', 'Estimación'),

  /// Destapa el puente (ADR-0038).
  bridgeUnclog('bridge_unclog', 'Minijuego'),

  /// Antes de que llegue al río: separar desechos peligrosos (ADR-0038).
  hazardDrain('hazard_drain', 'Separar'),

  /// Ribera viva: restaurar la orilla con plantas nativas (ADR-0038).
  riverbank('riverbank', 'Restaurar'),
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
    this.sensitive = false,
    this.enabled = true,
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

  /// Tema delicado: no se muestra en el nivel 1 de lectura (plan §2.2).
  final bool sensitive;

  /// `false` si un admin la deshabilitó desde el panel (ADR-0029): no se
  /// ofrece en los Retos y el backend no da Gotas XP por ella.
  final bool enabled;

  /// Datos para jugarla; `null` si el contenido no los trae.
  final GameConfig? config;

  bool get isPlayable => config != null;

  bool get showsInHub => type.isGame && !sensitive && enabled;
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

final class RiverItem {
  const RiverItem({required this.name, required this.isTrash, this.iconName});

  final String name;
  final bool isTrash;
  final String? iconName;
}

/// Limpiador de Ríos (wireframe, estándar §13): la basura baja por el río y
/// se toca para sacarla; los animales y las hojas se dejan pasar. Con
/// [timeLimit] también se juega contra reloj (ADR-0028).
final class RiverCleanerConfig extends GameConfig {
  RiverCleanerConfig({
    required this.goal,
    required List<RiverItem> items,
    this.timeLimit,
    this.penalty = Duration.zero,
    this.explanation,
  }) : items = List.unmodifiable(items),
       assert(goal > 0),
       assert(items.any((item) => item.isTrash)),
       assert(items.any((item) => !item.isTrash)),
       assert(timeLimit == null || penalty < timeLimit);

  /// Basura que hay que sacar para completar el reto.
  final int goal;

  /// Lo que baja por el río, en el orden en que aparece (se repite).
  final List<RiverItem> items;

  /// Duración del contrarreloj; sin ella solo hay modo sin tiempo.
  final Duration? timeLimit;

  /// Lo que se pierde en el contrarreloj al tocar un ser vivo.
  final Duration penalty;
  final String? explanation;
}

/// Una de las respuestas posibles de un reto de clasificar: "Mito", "Dato",
/// "Repórtalo"…
final class ClassifyCategory {
  const ClassifyCategory({
    required this.id,
    required this.label,
    this.iconName,
  });

  final String id;
  final String label;

  /// Nombre del ícono en el contenido (`report`, `check`…); la UI lo traduce.
  final String? iconName;
}

/// Una tarjeta: lo que se clasifica y lo que la app explica al responder.
final class ClassifyCard {
  const ClassifyCard({
    required this.text,
    required this.answer,
    required this.explanation,
    this.sourceLabel,
    this.sourceUrl,
    this.iconName,
  });

  final String text;

  /// `id` de la [ClassifyCategory] correcta.
  final String answer;
  final String explanation;

  /// De dónde sale el dato: una sección del periódico ("Puerta de la Ciudad
  /// (B2)") o una fuente oficial ("INEC · …", ADR-0038).
  final String? sourceLabel;

  /// Solo en las fuentes oficiales: la página que respalda el dato.
  final String? sourceUrl;

  /// El objeto que se separa en "Antes de que llegue al río".
  final String? iconName;
}

/// Qué ofrece la app al terminar un reto de clasificar.
enum ClassifyFollowUp {
  /// "Hacer un reporte" (¿Esto se reporta?).
  report('report');

  const ClassifyFollowUp(this.id);

  final String id;

  /// `null` si el contenido no lo trae o no se reconoce.
  static ClassifyFollowUp? fromId(String? id) {
    for (final followUp in values) {
      if (followUp.id == id) return followUp;
    }
    return null;
  }
}

/// Clasificar tarjetas en categorías: "Mitos y datos" y "¿Esto se reporta?"
/// (ADR-0028). Cada tarjeta cita su fuente en el periódico.
final class ClassifyConfig extends GameConfig {
  ClassifyConfig({
    required List<ClassifyCategory> categories,
    required List<ClassifyCard> cards,
    this.followUp,
    this.explanation,
  }) : categories = List.unmodifiable(categories),
       cards = List.unmodifiable(cards),
       assert(categories.length >= 2),
       assert(cards.isNotEmpty),
       assert(
         cards.every(
           (card) => categories.any((category) => category.id == card.answer),
         ),
         'Cada tarjeta responde con una de las categorías',
       );

  final List<ClassifyCategory> categories;
  final List<ClassifyCard> cards;
  final ClassifyFollowUp? followUp;

  /// Se muestra al terminar: la idea que se lleva quien juega.
  final String? explanation;

  /// La categoría [id]; `null` si no existe.
  ClassifyCategory? category(String id) {
    for (final category in categories) {
      if (category.id == id) return category;
    }
    return null;
  }
}

/// Una pregunta de "¿Cuánto crees?": un dato del periódico entre [min] y
/// [max], que se estima con un deslizador de paso [step].
final class EstimateQuestion {
  EstimateQuestion({
    required this.prompt,
    required this.unit,
    required this.min,
    required this.max,
    required this.step,
    required this.answer,
    required this.explanation,
    this.sourceLabel,
  }) : assert(min < max && step > 0),
       assert(answer >= min && answer <= max);

  final String prompt;

  /// "l/m²", "cm", "%".
  final String unit;
  final double min;
  final double max;
  final double step;
  final double answer;
  final String explanation;
  final String? sourceLabel;
}

/// ¿Cuánto crees? (ADR-0028): estimar datos reales del periódico.
final class EstimateConfig extends GameConfig {
  EstimateConfig(List<EstimateQuestion> questions, {this.explanation})
    : questions = List.unmodifiable(questions),
      assert(questions.isNotEmpty);

  final List<EstimateQuestion> questions;
  final String? explanation;
}

/// Destapa el puente (ADR-0038): la basura baja hacia un puente y, si se
/// atora, lo tapa; con el tapón lleno el río se desborda ("efecto represa"
/// del periódico). Los seres vivos se dejan pasar.
final class BridgeConfig extends GameConfig {
  BridgeConfig({
    required this.goal,
    required this.capacity,
    required this.travelTime,
    required List<RiverItem> items,
    this.timeLimit,
    this.explanation,
    this.sourceLabel,
  }) : items = List.unmodifiable(items),
       assert(goal > 0 && capacity > 0),
       assert(travelTime > Duration.zero),
       assert(items.any((item) => item.isTrash)),
       assert(items.any((item) => !item.isTrash));

  /// Sin tiempo: la basura que hay que sacar para completar el reto.
  final int goal;

  /// Contra reloj: la basura atorada que tapa el puente y desborda el río.
  final int capacity;

  /// Lo que tarda algo en bajar hasta el puente, contra reloj.
  final Duration travelTime;

  /// Lo que baja por el río, en el orden en que aparece (se repite).
  final List<RiverItem> items;

  /// Lo que hay que aguantar sin que el río se desborde; sin él, solo hay
  /// modo sin tiempo.
  final Duration? timeLimit;
  final String? explanation;

  /// La sección del periódico que cuenta el efecto represa.
  final String? sourceLabel;
}

/// Antes de que llegue al río (ADR-0038): un objeto baja por el desagüe y
/// hay que decidir a dónde va antes de que llegue al agua. Las categorías y
/// las tarjetas son las de un reto de clasificar, con [timePerCard].
final class DrainConfig extends GameConfig {
  DrainConfig({
    required List<ClassifyCategory> categories,
    required List<ClassifyCard> cards,
    this.timePerCard,
    this.explanation,
  }) : categories = List.unmodifiable(categories),
       cards = List.unmodifiable(cards),
       assert(categories.length >= 2),
       assert(cards.isNotEmpty),
       assert(timePerCard == null || timePerCard > Duration.zero),
       assert(
         cards.every(
           (card) => categories.any((category) => category.id == card.answer),
         ),
         'Cada tarjeta responde con una de las categorías',
       );

  final List<ClassifyCategory> categories;
  final List<ClassifyCard> cards;

  /// Lo que tarda cada objeto en llegar al río; sin él, solo hay modo sin
  /// tiempo.
  final Duration? timePerCard;

  /// Se muestra al terminar.
  final String? explanation;

  ClassifyCategory? category(String id) {
    for (final category in categories) {
      if (category.id == id) return category;
    }
    return null;
  }
}

/// Lo que se puede hacer en un tramo de la ribera.
final class RiverbankChoice {
  const RiverbankChoice({
    required this.label,
    required this.isGood,
    required this.explanation,
    this.iconName,
    this.sourceLabel,
    this.sourceUrl,
  });

  final String label;

  /// Protege la orilla (plantas nativas) o la daña.
  final bool isGood;
  final String explanation;
  final String? iconName;
  final String? sourceLabel;
  final String? sourceUrl;
}

/// La fauna que vuelve a un tramo restaurado.
final class RiverbankVisitor {
  const RiverbankVisitor({required this.message, this.iconName});

  /// Lo que se cuenta al restaurar el tramo: "Volvió el mirlo".
  final String message;
  final String? iconName;
}

/// Un tramo de la orilla con un problema.
final class RiverbankStretch {
  RiverbankStretch({
    required this.place,
    required this.problem,
    required List<RiverbankChoice> choices,
    required this.visitor,
  }) : choices = List.unmodifiable(choices),
       assert(choices.any((choice) => choice.isGood)),
       assert(choices.any((choice) => !choice.isGood));

  /// Dónde está, en el periódico ("Capulí I").
  final String place;
  final String problem;
  final List<RiverbankChoice> choices;
  final RiverbankVisitor visitor;
}

/// Ribera viva (ADR-0038): se restaura la orilla tramo por tramo eligiendo
/// qué hacer en cada uno.
final class RiverbankConfig extends GameConfig {
  RiverbankConfig(List<RiverbankStretch> stretches, {this.explanation})
    : stretches = List.unmodifiable(stretches),
      assert(stretches.isNotEmpty);

  final List<RiverbankStretch> stretches;
  final String? explanation;
}
