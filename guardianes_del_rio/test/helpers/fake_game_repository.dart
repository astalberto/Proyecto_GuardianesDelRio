import 'package:guardianes_del_rio/core/domain/entities/zone.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/game.dart';
import 'package:guardianes_del_rio/features/games/domain/repositories/game_repository.dart';

/// Catálogo pequeño para pruebas, sin leer assets. Tiene lo que importa a la
/// Zona de juegos: trivias, minijuegos, piezas de lectura y un tema sensible.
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
        config: WordSearchConfig(words: const ['LOJA'], grid: const ['LOJA']),
      ),
      const GameActivity(
        id: 'A5-quiz',
        type: GameActivityType.quiz,
        title: 'Trivia del río Malacatos',
        description: 'Responde 3 preguntas.',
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
        config: CrosswordConfig(const [
          CrosswordClue(
            direction: CrosswordDirection.vertical,
            clue: 'Elemento indispensable para la vida',
            answer: 'AGUA',
          ),
        ]),
      ),
      const GameActivity(
        id: 'C7-match',
        type: GameActivityType.matchLines,
        title: 'Une con líneas',
        description: '¿Conoces el río?',
        requiresImage: true,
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
