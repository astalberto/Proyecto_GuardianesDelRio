import 'package:guardianes_del_rio/core/domain/entities/zone.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/game.dart';
import 'package:guardianes_del_rio/features/games/domain/repositories/game_repository.dart';

/// Sopa de letras de 4 × 4: LOJA en la fila de arriba y RIO bajando por la
/// primera columna desde la segunda fila.
WordSearchConfig sampleWordSearch() => WordSearchConfig(
  words: const ['LOJA', 'RIO'],
  grid: const ['LOJA', 'RXXX', 'IXXX', 'OXXX'],
);

/// AGUA (vertical) y CAUCE (horizontal) se cruzan en la U.
CrosswordConfig sampleCrossword() => CrosswordConfig(const [
  CrosswordClue(
    direction: CrosswordDirection.vertical,
    clue: 'Elemento indispensable para la vida',
    answer: 'AGUA',
  ),
  CrosswordClue(
    direction: CrosswordDirection.horizontal,
    clue: 'Camino por donde corre el río',
    answer: 'CAUCE',
  ),
]);

ChoiceRoundsConfig sampleDetective() => ChoiceRoundsConfig([
  ChoiceRound(
    prompt: '¿Por qué se inundó? Toca las 2 causas.',
    mode: ChoiceMode.find,
    explanation: 'La lluvia y la basura en el cauce.',
    options: const [
      ChoiceOption(text: 'Llovió muy fuerte', correct: true, iconName: 'rain'),
      ChoiceOption(text: 'Los peces nadaron', correct: false, iconName: 'fish'),
      ChoiceOption(
        text: 'Basura en el cauce',
        correct: true,
        iconName: 'trash',
      ),
    ],
  ),
  ChoiceRound(
    prompt: 'El río es importante porque…',
    mode: ChoiceMode.choose,
    options: const [
      ChoiceOption(text: 'da vida', correct: true),
      ChoiceOption(text: 'es historia', correct: true),
    ],
  ),
]);

/// S → derecha → alcantarilla tapada (se limpia) → abajo → río.
MazeConfig sampleMaze() => MazeConfig(
  rows: const ['S.T', '##.', '##G'],
  startLabel: 'Lluvia',
  goalLabel: 'Río',
  blockLabel: 'Alcantarilla tapada',
  explanation: 'La basura tapa las alcantarillas.',
);

MatchConfig sampleMatch() => MatchConfig(const [
  MatchPair(left: 'Río Zamora', right: 'El río principal de Loja'),
  MatchPair(left: 'Contaminación', right: 'Basura en el agua'),
], explanation: 'El río atraviesa Loja.');

RiverCleanerConfig sampleCleaner() => RiverCleanerConfig(
  goal: 2,
  items: const [
    RiverItem(name: 'Botella', isTrash: true, iconName: 'bottle'),
    RiverItem(name: 'Pez', isTrash: false, iconName: 'fish'),
    RiverItem(name: 'Lata', isTrash: true, iconName: 'can'),
  ],
  explanation: 'Cada basura que no botas es una menos en el río.',
);

/// Catálogo pequeño para pruebas, sin leer assets. Tiene lo que importa a la
/// Zona de juegos: trivias, una partida de cada mecánica, piezas de lectura,
/// un tema sensible, una actividad sin adaptación y el juego destacado.
List<Game> sampleGames() => [
  Game(
    id: 'A5',
    zone: Zone.south,
    title: 'Entretenimiento — Zona Sur',
    activities: [
      const GameActivity(
        id: 'A5-joke',
        type: GameActivityType.joke,
        title: 'Chiste',
      ),
      GameActivity(
        id: 'A5-wordsearch',
        type: GameActivityType.wordSearch,
        title: 'Sopa de letras',
        description: 'Palabras de la Zona Sur.',
        difficulty: GameDifficulty.medium,
        config: sampleWordSearch(),
      ),
      const GameActivity(
        id: 'A5-quiz',
        type: GameActivityType.quiz,
        title: 'Trivia del río Malacatos',
        description: 'Responde 3 preguntas.',
        difficulty: GameDifficulty.easy,
        config: TriviaConfig(lessonId: 'leccion-malacatos-1'),
      ),
      GameActivity(
        id: 'A5-detective',
        type: GameActivityType.openQuestions,
        title: 'Detective del río',
        description: 'Descubre por qué se inundó.',
        difficulty: GameDifficulty.easy,
        config: sampleDetective(),
      ),
      GameActivity(
        id: 'A5-maze',
        type: GameActivityType.maze,
        title: 'Laberinto del agua',
        description: 'Sigue el agua en la lluvia.',
        requiresImage: true,
        config: sampleMaze(),
      ),
    ],
  ),
  Game(
    id: 'B4',
    zone: Zone.center,
    title: 'Entretenimiento — Zona Centro',
    activities: const [
      GameActivity(
        id: 'B4-comic',
        type: GameActivityType.comic,
        title: 'Lo que el río se llevó',
      ),
      GameActivity(
        id: 'B4-night-tale',
        type: GameActivityType.story,
        title: 'Relatos nocturnos',
        sensitive: true,
      ),
    ],
  ),
  Game(
    id: 'C7',
    zone: Zone.north,
    title: 'El río Zamora: aprende jugando',
    closingPhrase: 'Cuidar el río Zamora es proteger la vida.',
    activities: [
      const GameActivity(
        id: 'C7-true-false',
        type: GameActivityType.trueFalse,
        title: 'Trivia del río Zamora',
        description: 'Responde 4 preguntas.',
        config: TriviaConfig(lessonId: 'leccion-zamora-1'),
      ),
      GameActivity(
        id: 'C7-crossword',
        type: GameActivityType.crossword,
        title: 'Crucigrama ecológico',
        description: 'Pistas sobre el río.',
        config: sampleCrossword(),
      ),
      GameActivity(
        id: 'C7-match',
        type: GameActivityType.matchLines,
        title: 'Une con líneas',
        description: '¿Conoces el río?',
        requiresImage: true,
        config: sampleMatch(),
      ),
      const GameActivity(
        id: 'C7-visual',
        type: GameActivityType.visualChallenge,
        title: 'Reto visual',
        description: 'Sé detective del río.',
        requiresImage: true,
      ),
    ],
  ),
  Game(
    id: 'GDR',
    title: 'Juegos de Guardianes del Río',
    featured: true,
    activities: [
      GameActivity(
        id: 'GDR-limpiador',
        type: GameActivityType.riverCleaner,
        title: 'Limpiador de Ríos',
        description: 'Saca la basura y deja pasar a los animales.',
        instructions: 'Toca la basura que baja por el río.',
        difficulty: GameDifficulty.easy,
        config: sampleCleaner(),
      ),
    ],
  ),
];

final class FakeGameRepository implements GameRepository {
  FakeGameRepository([List<Game>? games]) : _games = games ?? sampleGames();

  final List<Game> _games;

  @override
  Future<List<Game>> getGames({Zone? zone}) async => [
    for (final game in _games)
      if (zone == null || game.zone == zone) game,
  ];

  @override
  Future<Game> getGame(String gameId) async => _games.firstWhere(
    (game) => game.id == gameId,
    orElse: () => throw NotFoundFailure('No existe el juego "$gameId"'),
  );
}
