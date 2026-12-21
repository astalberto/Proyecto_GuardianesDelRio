import 'package:guardianes_del_rio/core/data/progress/progress_rules.dart';
import 'package:guardianes_del_rio/core/domain/entities/content_photo.dart';
import 'package:guardianes_del_rio/core/domain/entities/player_progress.dart';
import 'package:guardianes_del_rio/core/domain/entities/river.dart';
import 'package:guardianes_del_rio/core/domain/entities/sector.dart';
import 'package:guardianes_del_rio/core/domain/entities/zone.dart';
import 'package:guardianes_del_rio/core/domain/events/progress_event.dart';
import 'package:guardianes_del_rio/core/domain/repositories/river_repository.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';

/// Río de prueba; [order] y [lng] solo importan si el test los compara.
River testRiver(
  String id,
  String name, {
  int order = 1,
  double lng = -79.2,
  bool highPriority = false,
  List<ContentPhoto> photos = const [],
}) => River(
  id: id,
  order: order,
  name: name,
  shortName: name.replaceFirst('Río ', ''),
  summary: 'Resumen de $name.',
  funFact: 'Dato de $name.',
  careTip: 'Cuida $name.',
  moreInfo: 'Más sobre $name.',
  highPriority: highPriority,
  ecoHighPriority: highPriority,
  photos: photos,
  course: [
    [GeoPoint(lat: -4.03, lng: lng), GeoPoint(lat: -3.97, lng: lng)],
  ],
);

/// Foto de prueba con un asset real de la app y crédito completo.
ContentPhoto testPhoto({
  int n = 1,
  String author = 'Martín Vasco',
  String? changes,
}) => ContentPhoto(
  asset: 'assets/images/img_rio_malacatos_$n.webp',
  alt: 'Foto $n del río entre muros y árboles.',
  author: author,
  license: 'CC BY-SA 4.0',
  licenseUrl: 'https://creativecommons.org/licenses/by-sa/4.0/',
  sourceUrl: 'https://commons.wikimedia.org/wiki/File:Rio_$n.jpg',
  changes: changes,
);

/// Sector de prueba: cada test fija solo lo que le importa.
Sector testSector(
  String id,
  String name, {
  Zone zone = Zone.south,
  List<String> riverIds = const ['malacatos'],
  double lat = -4.0,
  Set<SectorTopic> topics = const {SectorTopic.flood},
  List<SectorSpecies> species = const [
    SectorSpecies(commonName: 'Sauce', kind: SpeciesKind.flora),
  ],
  List<SectorTestimony> testimonies = const [
    SectorTestimony(quote: 'Me gusta el río.'),
  ],
  bool highPriority = false,
  String? lessonId,
  String? headline,
  String? shortName,
  List<SectorSection> sections = const [],
  List<SectorNews> news = const [],
}) => Sector(
  id: id,
  lessonId: lessonId,
  zone: zone,
  order: 1,
  name: name,
  shortName: shortName ?? name,
  headline: headline ?? 'Titular de $name',
  riverIds: riverIds,
  location: GeoPoint(lat: lat, lng: -79.2),
  topics: topics,
  summary: 'Resumen de $name.',
  funFact: 'Dato de $name.',
  careTip: 'Cuida $name.',
  coverage: {for (final service in BasicService.values) service: true},
  species: species,
  testimonies: testimonies,
  highPriority: highPriority,
  sections: sections,
  news: news,
);

/// Catálogo pequeño para pruebas, sin leer assets.
final class FakeRiverRepository implements RiverRepository {
  FakeRiverRepository({List<River>? rivers, List<Sector>? sectors})
    : _rivers =
          rivers ??
          [
            testRiver('malacatos', 'Río Malacatos'),
            testRiver('zamora', 'Río Zamora', order: 2, lng: -79.19),
          ],
      _sectors =
          sectors ??
          [
            testSector('A3', 'La Tebaida', lat: -4.02),
            testSector(
              'C1',
              'Parque Jipiro',
              zone: Zone.north,
              riverIds: const ['zamora'],
              lat: -3.98,
            ),
          ];

  final List<River> _rivers;
  final List<Sector> _sectors;

  @override
  Future<List<River>> getRivers() async => _rivers;

  @override
  Future<River> getRiver(String riverId) async => _rivers.firstWhere(
    (river) => river.id == riverId,
    orElse: () => throw NotFoundFailure(riverId),
  );

  @override
  Future<List<Sector>> getSectors({String? riverId, Zone? zone}) async => [
    for (final sector in _sectors)
      if ((riverId == null || sector.riverIds.contains(riverId)) &&
          (zone == null || sector.zone == zone))
        sector,
  ];

  @override
  Future<Sector> getSector(String sectorId) async => _sectors.firstWhere(
    (sector) => sector.id == sectorId,
    orElse: () => throw NotFoundFailure(sectorId),
  );
}

/// Reglas como las de `gamification.json`, en pequeño: puntos por respuesta,
/// trivia y lección, el reto diario de 3 preguntas, una misión de lección,
/// insignias y guardianes de muestra para el ranking.
ProgressRules mvpProgressRules() => ProgressRules(
  pointsByEvent: const {
    ProgressEventType.questionAnswered: 2,
    ProgressEventType.quizCompleted: 20,
    ProgressEventType.lessonCompleted: 30,
    ProgressEventType.gameCompleted: 30,
  },
  levels: const [
    LevelRule(level: 1, name: 'Explorador de Arcilla', minPoints: 0),
    LevelRule(level: 2, name: 'Explorador de Piedra', minPoints: 100),
  ],
  badges: const [
    BadgeRule(
      id: 'primera-trivia',
      name: 'Primera trivia',
      description: 'Completa tu primera trivia.',
      iconName: 'trophy',
      eventType: ProgressEventType.quizCompleted,
      count: 1,
    ),
    BadgeRule(
      id: 'lector-del-rio',
      name: 'Lector del río',
      description: 'Termina una lección.',
      iconName: 'book',
      eventType: ProgressEventType.lessonCompleted,
      count: 1,
    ),
  ],
  missions: const [
    MissionRule(
      id: 'reto-preguntas',
      cadence: MissionCadence.daily,
      title: 'Responde 3 preguntas',
      description: 'Pon a prueba lo que sabes.',
      eventType: ProgressEventType.questionAnswered,
      count: 3,
      rewardPoints: 50,
    ),
    MissionRule(
      id: 'mision-conoce-malacatos',
      cadence: MissionCadence.special,
      title: 'Conoce el río Malacatos',
      description: 'Completa la lección del parque La Tebaida.',
      eventType: ProgressEventType.lessonCompleted,
      refId: 'leccion-malacatos-1',
      count: 1,
      rewardPoints: 100,
    ),
  ],
  sampleRanking: const [
    RankingSample(alias: 'Cóndor Andino', points: 2180),
    RankingSample(alias: 'Colibrí Azul', points: 40),
  ],
);

ProgressRules testProgressRules() => ProgressRules(
  pointsByEvent: const {
    ProgressEventType.quizCompleted: 20,
    ProgressEventType.gameCompleted: 30,
  },
  levels: const [
    LevelRule(level: 1, name: 'Explorador de Arcilla', minPoints: 0),
    LevelRule(level: 2, name: 'Explorador de Piedra', minPoints: 100),
  ],
  badges: const [
    BadgeRule(
      id: 'primera-trivia',
      name: 'Primera trivia',
      description: 'Completa tu primera trivia.',
      iconName: 'trophy',
      eventType: ProgressEventType.quizCompleted,
      count: 1,
    ),
  ],
  missions: const [],
);
