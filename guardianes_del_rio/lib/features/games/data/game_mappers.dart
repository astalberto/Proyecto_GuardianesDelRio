import '../../../core/data/content/content_mappers.dart';
import '../../../core/domain/entities/zone.dart';
import '../domain/entities/game.dart';

// Mapeos del contenido de juegos. `game_overlay.json` agrega el título corto, la
// descripción, la dificultad, la lección de cada trivia y la adaptación jugable
// (`play`) al exportar (ADR-0018, ADR-0024). Los juegos propios de la app
// llegan sin `zoneId` y con `featured`.

Game gameFromJson(Json json) => Game(
  id: json['id'] as String,
  zone: switch (json['zoneId']) {
    final String zoneId => Zone.fromId(zoneId),
    _ => null,
  },
  featured: json['featured'] == true,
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
    difficulty: GameDifficulty.fromId(json['difficulty'] as String?),
    requiresImage: json['requiresImage'] == true,
    sensitive: json['sensitive'] == true,
    config: _configFromJson(type, json),
  );
}

GameConfig? _configFromJson(GameActivityType type, Json json) {
  if (json['lessonId'] case final String lessonId) {
    return TriviaConfig(lessonId: lessonId);
  }
  final play = json['play'] as Json?;
  return switch (type) {
    GameActivityType.wordSearch => WordSearchConfig(
      words: (json['words'] as List).cast<String>(),
      grid: (json['grid'] as List).cast<String>(),
    ),
    GameActivityType.crossword => CrosswordConfig([
      for (final clue in json['clues'] as List) _clueFromJson(clue as Json),
    ]),
    GameActivityType.openQuestions ||
    GameActivityType.spotTheErrors ||
    GameActivityType.visualChallenge when play != null => ChoiceRoundsConfig([
      for (final round in play['rounds'] as List) _roundFromJson(round as Json),
    ]),
    GameActivityType.matchLines when play != null => MatchConfig([
      for (final pair in play['pairs'] as List) _pairFromJson(pair as Json),
    ], explanation: play['explanation'] as String?),
    GameActivityType.maze when play != null => MazeConfig(
      rows: (play['maze'] as List).cast<String>(),
      startLabel: play['startLabel'] as String? ?? 'Inicio',
      goalLabel: play['goalLabel'] as String? ?? 'Río',
      blockLabel: play['blockLabel'] as String? ?? 'Basura',
      explanation: play['explanation'] as String?,
    ),
    GameActivityType.riverCleaner when play != null => RiverCleanerConfig(
      goal: play['goal'] as int,
      items: [
        for (final item in play['items'] as List)
          _riverItemFromJson(item as Json),
      ],
      explanation: play['explanation'] as String?,
    ),
    _ => null,
  };
}

CrosswordClue _clueFromJson(Json json) => CrosswordClue(
  direction: CrosswordDirection.values.byName(json['direction'] as String),
  clue: json['clue'] as String,
  answer: json['answer'] as String,
);

ChoiceRound _roundFromJson(Json json) => ChoiceRound(
  title: json['title'] as String?,
  prompt: json['prompt'] as String,
  mode: ChoiceMode.fromId(json['mode'] as String),
  explanation: json['explanation'] as String?,
  options: [
    for (final option in json['options'] as List)
      ChoiceOption(
        text: (option as Json)['text'] as String,
        correct: option['correct'] == true,
        iconName: option['icon'] as String?,
      ),
  ],
);

MatchPair _pairFromJson(Json json) => MatchPair(
  left: json['left'] as String,
  right: json['right'] as String,
  iconName: json['icon'] as String?,
);

RiverItem _riverItemFromJson(Json json) => RiverItem(
  name: json['name'] as String,
  isTrash: json['trash'] == true,
  iconName: json['icon'] as String?,
);
