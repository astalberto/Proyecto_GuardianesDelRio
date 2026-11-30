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

/// ¿Esto se reporta?: una situación por categoría.
ClassifyConfig sampleReportCheck() => ClassifyConfig(
  categories: const [
    ClassifyCategory(id: 'report', label: 'Repórtalo', iconName: 'report'),
    ClassifyCategory(
      id: 'safe_first',
      label: 'Aléjate y luego repórtalo',
      iconName: 'warning',
    ),
    ClassifyCategory(id: 'no_need', label: 'No hace falta', iconName: 'leaf'),
  ],
  cards: const [
    ClassifyCard(
      text: 'Una tubería descarga agua sucia al río.',
      answer: 'report',
      explanation: 'Repórtalo como «Aguas sucias».',
      sourceLabel: 'Comil (C4)',
    ),
    ClassifyCard(
      text: 'El río creció de golpe y arrastra troncos.',
      answer: 'safe_first',
      explanation: 'Primero aléjate de la orilla y de los puentes.',
      sourceLabel: 'El León (B1)',
    ),
    ClassifyCard(
      text: 'Hay colibríes en los arbustos de la orilla.',
      answer: 'no_need',
      explanation: 'Son parte de la vida del río.',
    ),
  ],
  followUp: ClassifyFollowUp.report,
  explanation: 'Y si hay peligro, primero tu seguridad.',
);

/// Mitos y datos: dos tarjetas.
ClassifyConfig sampleMyths() => ClassifyConfig(
  categories: const [
    ClassifyCategory(id: 'myth', label: 'Mito', iconName: 'cross'),
    ClassifyCategory(id: 'fact', label: 'Dato', iconName: 'check'),
  ],
  cards: const [
    ClassifyCard(
      text: 'La basura que cae al río desaparece.',
      answer: 'myth',
      explanation: 'Mito. Se estanca en el cauce.',
      sourceLabel: 'La Tebaida (A3)',
    ),
    ClassifyCard(
      text: 'La basura atorada bajo un puente desborda el río.',
      answer: 'fact',
      explanation: 'Dato. Funciona como una represa.',
      sourceLabel: 'Puerta de la Ciudad (B2)',
    ),
  ],
  explanation: 'Compartir los datos también es cuidar el río.',
);

/// ¿Cuánto crees?: dos datos.
EstimateConfig sampleEstimate() => EstimateConfig([
  EstimateQuestion(
    prompt: '¿Cuánta lluvia cayó en 24 horas?',
    unit: 'l/m²',
    min: 0,
    max: 150,
    step: 1,
    answer: 76.6,
    explanation: 'Cayeron 76,6 litros por metro cuadrado.',
    sourceLabel: 'Puerta de la Ciudad (B2)',
  ),
  EstimateQuestion(
    prompt: '¿Qué parte del suelo de La Tebaida es residencial?',
    unit: '%',
    min: 0,
    max: 100,
    step: 1,
    answer: 70,
    explanation: 'El 70 %.',
  ),
], explanation: 'Los datos ayudan a dimensionar el problema.');

/// Contrarreloj de 60 segundos con meta de 2 basuras.
RiverCleanerConfig sampleCleaner() => RiverCleanerConfig(
  goal: 2,
  items: const [
    RiverItem(name: 'Botella', isTrash: true, iconName: 'bottle'),
    RiverItem(name: 'Pez', isTrash: false, iconName: 'fish'),
    RiverItem(name: 'Lata', isTrash: true, iconName: 'can'),
  ],
  timeLimit: const Duration(seconds: 60),
  penalty: const Duration(seconds: 3),
  explanation: 'Cada basura que no botas es una menos en el río.',
);

/// Catálogo pequeño para pruebas, sin leer assets. Tiene lo que importa a los
/// Retos: trivias, una partida de cada mecánica, piezas de lectura, un tema
/// sensible, una actividad sin datos para jugar y los retos destacados.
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
        description: 'Responde 4 preguntas.',
        difficulty: GameDifficulty.medium,
        config: TriviaConfig(lessonId: 'leccion-malacatos-1'),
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
      // Sin datos para jugar (contenido incompleto): no se ofrece.
      const GameActivity(
        id: 'C7-wordsearch',
        type: GameActivityType.wordSearch,
        title: 'Sopa de letras',
        description: 'Palabras del río Zamora.',
      ),
    ],
  ),
  Game(
    id: 'GDR',
    title: 'Retos de Guardianes del Río',
    featured: true,
    activities: [
      GameActivity(
        id: 'GDR-reportar',
        type: GameActivityType.reportCheck,
        title: '¿Esto se reporta?',
        description: 'Situaciones reales del río: decide qué hacer.',
        instructions: 'Elige qué harías en cada situación.',
        difficulty: GameDifficulty.easy,
        config: sampleReportCheck(),
      ),
      GameActivity(
        id: 'GDR-estimar',
        type: GameActivityType.estimate,
        title: '¿Cuánto crees?',
        description: 'Datos reales del periódico: estima y compara.',
        difficulty: GameDifficulty.medium,
        config: sampleEstimate(),
      ),
      GameActivity(
        id: 'GDR-mitos',
        type: GameActivityType.mythOrFact,
        title: 'Mitos y datos',
        description: '¿Mito o dato?',
        difficulty: GameDifficulty.medium,
        config: sampleMyths(),
      ),
      GameActivity(
        id: 'GDR-limpiador',
        type: GameActivityType.riverCleaner,
        title: 'Limpiador de Ríos',
        description: 'Saca toda la basura que puedas en 60 segundos.',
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
