import '../../domain/entities/content_photo.dart';
import '../../domain/entities/river.dart';
import '../../domain/entities/sector.dart';
import '../../domain/entities/zone.dart';

// Mapeos de los documentos de contenido a entidades. Los campos son los mismos
// que tendrán los documentos en Firestore: pasar al SDK no cambia este archivo.

typedef Json = Map<String, dynamic>;

/// Valor de `priority` del contenido que da Gotas XP al consultarlo (ADR-0027).
const _highPriority = 'high';

List<Json> _maps(Object? value) =>
    value == null ? const [] : (value as List).cast<Json>();

List<String> _strings(Object? value) =>
    value == null ? const [] : (value as List).cast<String>();

River riverFromJson(Json json) => River(
  id: json['id'] as String,
  order: json['order'] as int,
  name: json['name'] as String,
  shortName: json['shortName'] as String,
  summary: json['summary'] as String,
  funFact: json['funFact'] as String,
  careTip: json['careTip'] as String,
  moreInfo: json['moreInfo'] as String,
  lessonId: json['lessonId'] as String?,
  highPriority: json['priority'] == _highPriority,
  ecoHighPriority: json['ecoPriority'] == _highPriority,
  photos: [
    for (final photo in _maps(json['photos'])) contentPhotoFromJson(photo),
  ],
  course: [
    for (final line in json['course'] as List)
      [
        for (final point in line as List)
          GeoPoint(
            lng: ((point as List)[0] as num).toDouble(),
            lat: (point[1] as num).toDouble(),
          ),
      ],
  ],
);

/// Foto con licencia libre y su crédito (ADR-0033).
ContentPhoto contentPhotoFromJson(Json json) => ContentPhoto(
  asset: json['asset'] as String,
  alt: json['alt'] as String,
  author: json['author'] as String,
  license: json['license'] as String,
  licenseUrl: json['licenseUrl'] as String,
  sourceUrl: json['sourceUrl'] as String,
  changes: json['changes'] as String?,
);

Sector sectorFromJson(Json json, {String? lessonId}) {
  final location = json['location'] as Json;
  final coverage = json['coverage'] as Json;
  final treatment = json['waterTreatment'] as Json?;
  final rainfall = json['rainfallEvent'] as Json?;
  return Sector(
    id: json['id'] as String,
    zone: Zone.fromId(json['zoneId'] as String),
    order: json['order'] as int,
    name: json['name'] as String,
    shortName: json['shortName'] as String,
    headline: json['headline'] as String,
    riverIds: _strings(json['rivers']),
    location: GeoPoint(
      lat: (location['lat'] as num).toDouble(),
      lng: (location['lng'] as num).toDouble(),
    ),
    topics: {for (final id in _strings(json['topics'])) SectorTopic.fromId(id)},
    summary: json['summary'] as String,
    funFact: json['funFact'] as String,
    careTip: json['careTip'] as String,
    coverage: {
      for (final service in BasicService.values)
        service: coverage[service.id] == true,
    },
    sections: [
      for (final section in _maps(json['sections']))
        SectorSection(
          id: section['id'] as String,
          title: section['title'] as String,
          kicker: section['kicker'] as String?,
          subtitle: section['subtitle'] as String?,
          paragraphs: _strings(section['paragraphs']),
          items: _strings(section['items']),
        ),
    ],
    news: [
      for (final item in _maps(json['news']))
        SectorNews(
          headline: item['headline'] as String,
          body: item['body'] as String?,
          source: item['source'] as String?,
        ),
    ],
    landmarks: _strings(json['landmarks']),
    species: [
      for (final item in _maps(json['species']))
        SectorSpecies(
          commonName: item['commonName'] as String,
          scientificName: item['scientificName'] as String?,
          kind: item['kind'] == 'fauna' ? SpeciesKind.fauna : SpeciesKind.flora,
          origin: item['origin'] as String?,
          toxic: item['toxic'] == true,
        ),
    ],
    testimonies: [
      for (final item in _maps(json['testimonies']))
        SectorTestimony(
          quote: item['quote'] as String,
          speaker: item['speaker'] as String?,
          role: item['role'] as String?,
          sensitive: item['sensitive'] == true,
        ),
    ],
    issues: _strings(json['issues']),
    highPriority: json['priority'] == _highPriority,
    lessonId: lessonId,
    waterTreatment: treatment == null
        ? null
        : WaterTreatment(
            treatedPct: (treatment['treatedPct'] as num).round(),
            untreatedPct: (treatment['untreatedPct'] as num).round(),
          ),
    rainfallEvent: rainfall == null
        ? null
        : RainfallEvent(
            date: DateTime.parse(rainfall['date'] as String),
            litersPerSquareMeter: (rainfall['rain24hLm2'] as num).toDouble(),
          ),
  );
}
