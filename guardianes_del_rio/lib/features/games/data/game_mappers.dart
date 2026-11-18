import '../../../core/data/content/content_mappers.dart';
import '../../../core/domain/entities/zone.dart';
import '../domain/entities/game.dart';

// Mapeos del contenido de juegos. `game_overlay.json` agrega el título corto, la
// descripción y la lección de cada trivia al exportar (ADR-0018).

Game gameFromJson(Json json) => Game(
  id: json['id'] as String,
  zone: Zone.fromId(json['zoneId'] as String),
  title: json['title'] as String,
  closingPhrase: json['closingPhrase'] as String?,
  activities: [
    for (final activity in json['activities'] as List)
      _activityFromJson(activity as Json),
  ],
);

GameActivity _activityFromJson(Json json) {
  final type = GameActivityType.fromId(json['type'] as String);
  return GameActivity(
    id: json['id'] as String,
    type: type,
    title: json['title'] as String,
    description: json['description'] as String?,
    subtitle: json['subtitle'] as String?,
    instructions: json['instructions'] as String?,
    requiresImage: json['requiresImage'] == true,
    sensitive: json['sensitive'] == true,
    config: _configFromJson(type, json),
  );
}

GameConfig? _configFromJson(GameActivityType type, Json json) {
  if (json['lessonId'] case final String lessonId) {
    return TriviaConfig(lessonId: lessonId);
  }
  return switch (type) {
    GameActivityType.wordSearch => WordSearchConfig(
      words: (json['words'] as List).cast<String>(),
      grid: (json['grid'] as List).cast<String>(),
    ),
    GameActivityType.crossword => CrosswordConfig([
      for (final clue in json['clues'] as List) _clueFromJson(clue as Json),
    ]),
    _ => null,
  };
}

CrosswordClue _clueFromJson(Json json) => CrosswordClue(
  direction: CrosswordDirection.values.byName(json['direction'] as String),
  clue: json['clue'] as String,
  answer: json['answer'] as String,
);
