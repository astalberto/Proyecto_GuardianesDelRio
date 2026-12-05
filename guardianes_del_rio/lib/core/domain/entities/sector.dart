import 'river.dart';
import 'zone.dart';

/// Temas ambientales que el periódico documenta en un sector. Son las capas
/// que filtran el mapa; no son mediciones ni alertas en vivo.
enum SectorTopic {
  flood('flood', 'Inundación'),
  pollution('pollution', 'Contaminación'),
  landslide('landslide', 'Deslaves');

  const SectorTopic(this.id, this.label);

  final String id;
  final String label;

  static SectorTopic fromId(String id) => values.firstWhere(
    (topic) => topic.id == id,
    orElse: () => throw ArgumentError.value(id, 'id', 'Tema desconocido'),
  );
}

enum BasicService {
  sewerage('sewerage', 'Alcantarillado'),
  drinkingWater('drinkingWater', 'Agua potable'),
  wasteCollection('wasteCollection', 'Recolección de basura'),
  electricity('electricity', 'Electricidad');

  const BasicService(this.id, this.label);

  final String id;
  final String label;
}

enum SpeciesKind { flora, fauna }

final class SectorSpecies {
  const SectorSpecies({
    required this.commonName,
    required this.kind,
    this.scientificName,
    this.origin,
    this.toxic = false,
  });

  final String commonName;
  final String? scientificName;
  final SpeciesKind kind;

  /// `nativa`, `introducida` o `cultivada`, si el periódico lo indica.
  final String? origin;

  /// Planta que no se debe tocar: la app lo advierte.
  final bool toxic;
}

/// Voz de una persona del sector. Sin nombre ni edad si es menor de edad
/// (regla 7). [sensitive] la deja solo en el nivel 2 de lectura (plan §2.2).
final class SectorTestimony {
  const SectorTestimony({
    required this.quote,
    this.speaker,
    this.role,
    this.sensitive = false,
  });

  final String quote;
  final String? speaker;
  final String? role;
  final bool sensitive;
}

/// Apartado del reportaje del periódico (nivel 2 de lectura).
final class SectorSection {
  SectorSection({
    required this.id,
    required this.title,
    this.kicker,
    this.subtitle,
    List<String> paragraphs = const [],
    List<String> items = const [],
  }) : paragraphs = List.unmodifiable(paragraphs),
       items = List.unmodifiable(items);

  final String id;
  final String title;
  final String? kicker;
  final String? subtitle;
  final List<String> paragraphs;
  final List<String> items;
}

final class SectorNews {
  const SectorNews({required this.headline, this.body, this.source});

  final String headline;
  final String? body;
  final String? source;
}

/// Porcentaje de aguas residuales tratadas (dato del periódico, sector C6).
final class WaterTreatment {
  const WaterTreatment({required this.treatedPct, required this.untreatedPct});

  final int treatedPct;
  final int untreatedPct;
}

/// Lluvia extrema documentada por el periódico (sector B2).
final class RainfallEvent {
  const RainfallEvent({required this.date, required this.litersPerSquareMeter});

  final DateTime date;
  final double litersPerSquareMeter;
}

/// Especies distintas registradas en [sectors]: la misma especie en dos
/// sectores cuenta una vez.
int countDistinctSpecies(Iterable<Sector> sectors) => {
  for (final sector in sectors)
    for (final species in sector.species) species.commonName.toLowerCase(),
}.length;

/// Sector del periódico (`A1`…`C6`). Un sector puede tocar varios ríos.
final class Sector {
  Sector({
    required this.id,
    required this.zone,
    required this.order,
    required this.name,
    required this.shortName,
    required this.headline,
    required List<String> riverIds,
    required this.location,
    required Set<SectorTopic> topics,
    required this.summary,
    required this.funFact,
    required this.careTip,
    required Map<BasicService, bool> coverage,
    List<SectorSection> sections = const [],
    List<SectorNews> news = const [],
    List<String> landmarks = const [],
    List<SectorSpecies> species = const [],
    List<SectorTestimony> testimonies = const [],
    List<String> issues = const [],
    this.waterTreatment,
    this.rainfallEvent,
    this.highPriority = false,
    this.lessonId,
  }) : riverIds = List.unmodifiable(riverIds),
       topics = Set.unmodifiable(topics),
       coverage = Map.unmodifiable(coverage),
       sections = List.unmodifiable(sections),
       news = List.unmodifiable(news),
       landmarks = List.unmodifiable(landmarks),
       species = List.unmodifiable(species),
       testimonies = List.unmodifiable(testimonies),
       issues = List.unmodifiable(issues);

  final String id;
  final Zone zone;
  final int order;
  final String name;

  /// Nombre corto para el mapa y las listas.
  final String shortName;
  final String headline;
  final List<String> riverIds;

  /// Punto aproximado del tramo de río que corresponde al sector.
  final GeoPoint location;
  final Set<SectorTopic> topics;

  /// Nivel 1 de lectura (plan §2.2).
  final String summary;
  final String funFact;
  final String careTip;
  final Map<BasicService, bool> coverage;
  final List<SectorSection> sections;
  final List<SectorNews> news;
  final List<String> landmarks;
  final List<SectorSpecies> species;
  final List<SectorTestimony> testimonies;
  final List<String> issues;
  final WaterTreatment? waterTreatment;
  final RainfallEvent? rainfallEvent;

  /// Su historia da Gotas XP la primera vez que se consulta (`priority: high`,
  /// ADR-0027).
  final bool highPriority;

  /// La lección de este sector (ADR-0019), si tiene una. No viene en el
  /// documento del sector: la pone el catálogo cruzándolo con las lecciones.
  final String? lessonId;

  int get floraCount =>
      species.where((item) => item.kind == SpeciesKind.flora).length;

  int get faunaCount =>
      species.where((item) => item.kind == SpeciesKind.fauna).length;

  int get coveredServices => coverage.values.where((covered) => covered).length;

  /// Testimonios aptos para el nivel 1 de lectura.
  List<SectorTestimony> get openTestimonies => [
    for (final testimony in testimonies)
      if (!testimony.sensitive) testimony,
  ];
}
