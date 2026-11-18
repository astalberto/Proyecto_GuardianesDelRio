import 'package:guardianes_del_rio/core/data/progress/progress_rules.dart';
import 'package:guardianes_del_rio/core/domain/entities/player_progress.dart';
import 'package:guardianes_del_rio/core/domain/entities/river.dart';
import 'package:guardianes_del_rio/core/domain/entities/sector.dart';
import 'package:guardianes_del_rio/core/domain/entities/zone.dart';
import 'package:guardianes_del_rio/core/domain/events/progress_event.dart';
import 'package:guardianes_del_rio/core/domain/repositories/river_repository.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';

River _river(String id, String name, int order, double lng) => River(
  id: id,
  order: order,
  name: name,
  shortName: name.replaceFirst('Río ', ''),
  summary: 'Resumen de $name.',
  funFact: 'Dato de $name.',
  careTip: 'Cuida $name.',
  moreInfo: 'Más sobre $name.',
  course: [
    [GeoPoint(lat: -4.03, lng: lng), GeoPoint(lat: -3.97, lng: lng)],
  ],
);

Sector _sector(String id, String name, Zone zone, String riverId, double lat) =>
    Sector(
      id: id,
      zone: zone,
      order: 1,
      name: name,
      shortName: name,
      headline: 'Titular de $name',
      riverIds: [riverId],
      location: GeoPoint(lat: lat, lng: -79.2),
      topics: {SectorTopic.flood},
      summary: 'Resumen de $name.',
      funFact: 'Dato de $name.',
      careTip: 'Cuida $name.',
      coverage: {for (final service in BasicService.values) service: true},
      species: const [
        SectorSpecies(commonName: 'Sauce', kind: SpeciesKind.flora),
      ],
      testimonies: const [SectorTestimony(quote: 'Me gusta el río.')],
    );

/// Catálogo pequeño para pruebas, sin leer assets.
final class FakeRiverRepository implements RiverRepository {
  final _rivers = [
    _river('malacatos', 'Río Malacatos', 1, -79.2),
    _river('zamora', 'Río Zamora', 2, -79.19),
  ];
  final _sectors = [
    _sector('A3', 'La Tebaida', Zone.south, 'malacatos', -4.02),
    _sector('C1', 'Parque Jipiro', Zone.north, 'zamora', -3.98),
  ];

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
  pointsByEvent: const {ProgressEventType.quizCompleted: 20},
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
