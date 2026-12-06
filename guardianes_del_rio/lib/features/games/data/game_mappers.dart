import '../../../core/data/content/content_mappers.dart';
import '../../../core/domain/entities/zone.dart';
import '../domain/entities/game.dart';

// Mapeos del contenido de juegos. `game_overlay.json` agrega el título corto, la
// descripción, la dificultad y la lección de cada trivia al exportar (ADR-0018);
// los retos propios de la app llegan sin `zoneId`, con `featured` y con sus datos
// en `play` (ADR-0024 y ADR-0028).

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
    sensitive: json['sensitive'] == true,
    // Falta en el contenido empaquetado: entonces está habilitada (DATA_MODEL).
    enabled: json['enabled'] != false,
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
    GameActivityType.riverCleaner when play != null => RiverCleanerConfig(
      goal: play['goal'] as int,
      items: [
        for (final item in play['items'] as List)
          _riverItemFromJson(item as Json),
      ],
      timeLimit: _seconds(play['timeLimitSeconds']),
      penalty: _seconds(play['penaltySeconds']) ?? Duration.zero,
      explanation: play['explanation'] as String?,
    ),
    GameActivityType.mythOrFact ||
    GameActivityType.reportCheck when play != null => ClassifyConfig(
      categories: [
        for (final category in play['categories'] as List)
          _categoryFromJson(category as Json),
      ],
      cards: [
        for (final card in play['cards'] as List) _cardFromJson(card as Json),
      ],
      followUp: ClassifyFollowUp.fromId(play['followUp'] as String?),
      explanation: play['explanation'] as String?,
    ),
    GameActivityType.estimate when play != null => EstimateConfig([
      for (final question in play['questions'] as List)
        _estimateFromJson(question as Json),
    ], explanation: play['explanation'] as String?),
    GameActivityType.bridgeUnclog when play != null => BridgeConfig(
      goal: play['goal'] as int,
      capacity: play['capacity'] as int,
      travelTime: _seconds(play['travelSeconds'])!,
      items: [
        for (final item in play['items'] as List)
          _riverItemFromJson(item as Json),
      ],
      timeLimit: _seconds(play['timeLimitSeconds']),
      explanation: play['explanation'] as String?,
      sourceLabel: play['sourceLabel'] as String?,
    ),
    GameActivityType.hazardDrain when play != null => DrainConfig(
      categories: [
        for (final category in play['categories'] as List)
          _categoryFromJson(category as Json),
      ],
      cards: [
        for (final card in play['cards'] as List) _cardFromJson(card as Json),
      ],
      timePerCard: _seconds(play['secondsPerCard']),
      explanation: play['explanation'] as String?,
    ),
    GameActivityType.riverbank when play != null => RiverbankConfig([
      for (final stretch in play['stretches'] as List)
        _stretchFromJson(stretch as Json),
    ], explanation: play['explanation'] as String?),
    _ => null,
  };
}

Duration? _seconds(Object? value) =>
    value is int ? Duration(seconds: value) : null;

CrosswordClue _clueFromJson(Json json) => CrosswordClue(
  direction: CrosswordDirection.values.byName(json['direction'] as String),
  clue: json['clue'] as String,
  answer: json['answer'] as String,
);

RiverItem _riverItemFromJson(Json json) => RiverItem(
  name: json['name'] as String,
  isTrash: json['trash'] == true,
  iconName: json['icon'] as String?,
);

ClassifyCategory _categoryFromJson(Json json) => ClassifyCategory(
  id: json['id'] as String,
  label: json['label'] as String,
  iconName: json['icon'] as String?,
);

ClassifyCard _cardFromJson(Json json) => ClassifyCard(
  text: json['text'] as String,
  answer: json['answer'] as String,
  explanation: json['explanation'] as String,
  sourceLabel: json['sourceLabel'] as String?,
  sourceUrl: json['sourceUrl'] as String?,
  iconName: json['icon'] as String?,
);

RiverbankStretch _stretchFromJson(Json json) {
  final visitor = json['visitor'] as Json;
  return RiverbankStretch(
    place: json['place'] as String,
    problem: json['problem'] as String,
    choices: [
      for (final choice in json['choices'] as List)
        _choiceFromJson(choice as Json),
    ],
    visitor: RiverbankVisitor(
      message: visitor['message'] as String,
      iconName: visitor['icon'] as String?,
    ),
  );
}

RiverbankChoice _choiceFromJson(Json json) => RiverbankChoice(
  label: json['label'] as String,
  isGood: json['good'] == true,
  explanation: json['explanation'] as String,
  iconName: json['icon'] as String?,
  sourceLabel: json['sourceLabel'] as String?,
  sourceUrl: json['sourceUrl'] as String?,
);

EstimateQuestion _estimateFromJson(Json json) => EstimateQuestion(
  prompt: json['prompt'] as String,
  unit: json['unit'] as String,
  min: (json['min'] as num).toDouble(),
  max: (json['max'] as num).toDouble(),
  step: (json['step'] as num).toDouble(),
  answer: (json['answer'] as num).toDouble(),
  explanation: json['explanation'] as String,
  sourceLabel: json['sourceLabel'] as String?,
);
