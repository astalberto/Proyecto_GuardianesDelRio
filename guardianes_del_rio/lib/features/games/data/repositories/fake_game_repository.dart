import '../../../../core/domain/entities/zone.dart';
import '../../../../core/error/failure.dart';
import '../../domain/entities/game.dart';
import '../../domain/repositories/game_repository.dart';

/// Juegos simulados con las actividades del periódico (A5 y C7 en
/// `firebase/seeds/games.json`).
final class FakeGameRepository implements GameRepository {
  FakeGameRepository({this.latency = const Duration(milliseconds: 300)});

  final Duration latency;

  @override
  Future<List<Game>> getGames({Zone? zone}) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    return [
      for (final game in _games.values)
        if (zone == null || game.zone == zone) game,
    ];
  }

  @override
  Future<Game> getGame(String gameId) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    return _games[gameId] ??
        (throw NotFoundFailure('No existe el juego "$gameId"'));
  }
}

final Map<String, Game> _games = {
  for (final game in [
    const Game(
      id: 'trivia-malacatos',
      title: 'Trivia del río Malacatos',
      description: 'Responde 3 preguntas sobre el parque La Tebaida.',
      zone: Zone.south,
      config: TriviaConfig(lessonId: 'leccion-malacatos-1'),
    ),
    Game(
      id: 'sopa-letras-sur',
      title: 'Sopa de letras del río Malacatos',
      description: 'Encuentra 12 palabras escondidas sobre la Zona Sur.',
      zone: Zone.south,
      config: WordSearchConfig(
        words: [
          'RÍOMALACATOS',
          'LOJA',
          'URBANO',
          'CANALIZADO',
          'TALUDES',
          'INUNDACIÓN',
          'CONTAMINACIÓN',
          'SUPERMAXI',
          'RECREACIÓN',
          'VEGETACIÓN',
          'MEMORIA',
          'TEBAIDA',
        ],
        grid: [
          'CÉONÑMMÍEVTÚS',
          'ONDIÓÑELBEÓOC',
          'NÓAIIIOMBDTKK',
          'TIZRXJCAOAPRC',
          'ACISAAIACREQO',
          'MALOBDMATCINÍ',
          'IDAOATLRREAAÁ',
          'NNNÜCAAEEBGSS',
          'AUACMJALRPIEZ',
          'CNCOJCKUUCUOV',
          'IIÍAIYÍÉHDHSÓ',
          'ÓREÓÑVQWMVEÚY',
          'NHNYÁJÓBKQTSÜ',
        ],
      ),
    ),
    const Game(
      id: 'trivia-zamora',
      title: 'Trivia del río Zamora',
      description: 'Responde 4 preguntas sobre el Parque Jipiro.',
      zone: Zone.north,
      config: TriviaConfig(lessonId: 'leccion-zamora-1'),
    ),
    Game(
      id: 'sopa-letras-norte',
      title: 'Sopa de letras del río Zamora',
      description: 'Encuentra 12 palabras sobre el río que cruza el norte.',
      zone: Zone.north,
      config: WordSearchConfig(
        words: [
          'DIVERSIDAD',
          'ALISO',
          'RIBERA',
          'VIDA',
          'SANEAMIENTO',
          'CAUCE',
          'ZAMORA',
          'PUENTES',
          'COLECTORES',
          'SAUCE',
          'LIMPIEZA',
          'HUMEDALES',
        ],
        grid: [
          'FDADISREVIDA',
          'OOLJAAIBERAA',
          'TVAUAUFLORZS',
          'NSIBECAUCEME',
          'EEODTENPIENR',
          'ILDIAGOPALPO',
          'MAALOJMZAAUT',
          'ADUOIIVIDREC',
          'EEASLORABENE',
          'NMNIUAGETBTL',
          'AUALENEIDIEO',
          'SHZAMORAARSC',
        ],
      ),
    ),
    Game(
      id: 'crucigrama-norte',
      title: 'Crucigrama ecológico del río Zamora',
      description: 'Resuelve 6 pistas sobre el río y su entorno.',
      zone: Zone.north,
      config: CrosswordConfig(const [
        CrosswordClue(
          direction: CrosswordDirection.vertical,
          clue: 'Plantas que crecen cerca del río',
          answer: 'VEGETACION',
        ),
        CrosswordClue(
          direction: CrosswordDirection.vertical,
          clue: 'Río principal de la ciudad de Loja',
          answer: 'ZAMORA',
        ),
        CrosswordClue(
          direction: CrosswordDirection.vertical,
          clue: 'Elemento indispensable para la vida',
          answer: 'AGUA',
        ),
        CrosswordClue(
          direction: CrosswordDirection.horizontal,
          clue: 'Conjunto de seres vivos y su entorno',
          answer: 'ECOSISTEMA',
        ),
        CrosswordClue(
          direction: CrosswordDirection.horizontal,
          clue: 'Acción necesaria para proteger el río',
          answer: 'CUIDAR',
        ),
        CrosswordClue(
          direction: CrosswordDirection.horizontal,
          clue: 'Zona natural que bordea el río',
          answer: 'RIBERA',
        ),
      ]),
    ),
  ])
    game.id: game,
};
