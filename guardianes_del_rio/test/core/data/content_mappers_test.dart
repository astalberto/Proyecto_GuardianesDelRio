import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/data/content/content_mappers.dart';
import 'package:guardianes_del_rio/core/domain/entities/sector.dart';
import 'package:guardianes_del_rio/core/domain/entities/zone.dart';

Json _riverJson() => {
  'id': 'malacatos',
  'order': 1,
  'name': 'Río Malacatos',
  'shortName': 'Malacatos',
  'summary': 'Resumen.',
  'funFact': 'Dato.',
  'careTip': 'Cuidado.',
  'moreInfo': 'Más.',
  'course': [
    [
      [-79.2, -4.05],
      [-79.21, -4.0],
    ],
  ],
};

Json _sectorJson() => {
  'id': 'B2',
  'zoneId': 'centro',
  'order': 2,
  'name': 'Parque Simón Bolívar - Puerta de la Ciudad',
  'shortName': 'Puerta de la Ciudad',
  'headline': 'Titular',
  'rivers': ['malacatos', 'zamora'],
  'location': {'lat': -3.99, 'lng': -79.2},
  'topics': ['flood', 'pollution'],
  'summary': 'Resumen.',
  'funFact': 'Dato.',
  'careTip': 'Cuidado.',
  'coverage': {'sewerage': true, 'drinkingWater': false},
};

void main() {
  group('riverFromJson', () {
    test('convierte el trazado de [lng, lat] a puntos', () {
      final river = riverFromJson(_riverJson());

      expect(river.id, 'malacatos');
      expect(river.lessonId, isNull);
      expect(river.course.single, hasLength(2));
      expect(river.course.single.first.lng, -79.2);
      expect(river.course.single.first.lat, -4.05);
    });

    test('lee la lección relacionada si existe', () {
      final river = riverFromJson({
        ..._riverJson(),
        'lessonId': 'leccion-malacatos-1',
      });

      expect(river.lessonId, 'leccion-malacatos-1');
    });

    test('lee qué da Gotas XP al consultarlo (ADR-0027)', () {
      final marked = riverFromJson({
        ..._riverJson(),
        'priority': 'high',
        'ecoPriority': 'high',
      });
      final plain = riverFromJson(_riverJson());

      expect((marked.highPriority, marked.ecoHighPriority), (true, true));
      expect((plain.highPriority, plain.ecoHighPriority), (false, false));
      expect(marked.ecoContentId, 'eco-${marked.id}');
    });

    test('lee las fotos con su crédito, en orden (ADR-0033)', () {
      final river = riverFromJson({
        ..._riverJson(),
        'photos': [
          {
            'asset': 'assets/images/img_rio_malacatos_1.webp',
            'alt': 'El río entre muros.',
            'author': 'Martín Vasco',
            'license': 'CC BY-SA 4.0',
            'licenseUrl': 'https://creativecommons.org/licenses/by-sa/4.0/',
            'sourceUrl': 'https://commons.wikimedia.org/wiki/File:Rio.jpg',
          },
          {
            'asset': 'assets/images/img_rio_malacatos_2.webp',
            'alt': 'Una garza.',
            'author': 'Dohnkan',
            'license': 'CC BY 4.0',
            'licenseUrl': 'https://creativecommons.org/licenses/by/4.0/',
            'sourceUrl': 'https://commons.wikimedia.org/wiki/File:Garza.jpg',
            'changes': 'Recortada',
          },
        ],
      });

      expect(river.photos.map((p) => p.asset), [
        'assets/images/img_rio_malacatos_1.webp',
        'assets/images/img_rio_malacatos_2.webp',
      ]);
      expect(river.photos.first.credit, 'Foto: Martín Vasco · CC BY-SA 4.0');
      expect(river.photos.first.changes, isNull);
      expect(river.photos.last.changes, 'Recortada');
    });

    test('un río sin fotos queda con la lista vacía', () {
      expect(riverFromJson(_riverJson()).photos, isEmpty);
    });

    test('falla si falta un campo obligatorio', () {
      expect(
        () => riverFromJson(_riverJson()..remove('name')),
        throwsA(isA<TypeError>()),
      );
    });
  });

  group('sectorFromJson', () {
    test('lee los campos obligatorios y deja vacíos los opcionales', () {
      final sector = sectorFromJson(_sectorJson());

      expect(sector.zone, Zone.center);
      expect(sector.riverIds, ['malacatos', 'zamora']);
      expect(sector.topics, {SectorTopic.flood, SectorTopic.pollution});
      expect(sector.location.lat, -3.99);
      expect(sector.sections, isEmpty);
      expect(sector.news, isEmpty);
      expect(sector.species, isEmpty);
      expect(sector.testimonies, isEmpty);
      expect(sector.waterTreatment, isNull);
      expect(sector.rainfallEvent, isNull);
    });

    test('priority: high marca la historia del sector (ADR-0027)', () {
      expect(sectorFromJson(_sectorJson()).highPriority, isFalse);
      expect(
        sectorFromJson({..._sectorJson(), 'priority': 'high'}).highPriority,
        isTrue,
      );
    });

    test('un servicio ausente cuenta como no cubierto', () {
      final sector = sectorFromJson(_sectorJson());

      expect(sector.coverage[BasicService.sewerage], isTrue);
      expect(sector.coverage[BasicService.drinkingWater], isFalse);
      expect(sector.coverage[BasicService.electricity], isFalse);
      expect(sector.coveredServices, 1);
    });

    test('lee especies, testimonios y datos opcionales', () {
      final sector = sectorFromJson({
        ..._sectorJson(),
        'sections': [
          {
            'id': 's1',
            'title': 'Historia',
            'paragraphs': ['Uno'],
            'items': ['Dos'],
          },
        ],
        'news': [
          {'headline': 'Noticia'},
        ],
        'landmarks': ['Puente'],
        'species': [
          {'commonName': 'Cicuta', 'kind': 'flora', 'toxic': true},
          {'commonName': 'Colibrí', 'kind': 'fauna'},
        ],
        'testimonies': [
          {'quote': 'Da miedo', 'sensitive': true},
          {'quote': 'Me gusta', 'speaker': 'Rosa', 'role': 'Vecina'},
        ],
        'issues': ['Basura'],
        'waterTreatment': {'treatedPct': 40, 'untreatedPct': 60.0},
        'rainfallEvent': {'date': '2025-03-10', 'rain24hLm2': 76.6},
      });

      expect(sector.sections.single.paragraphs, ['Uno']);
      expect(sector.news.single.body, isNull);
      expect(sector.landmarks, ['Puente']);
      expect(sector.species.first.toxic, isTrue);
      expect(sector.faunaCount, 1);
      expect(sector.floraCount, 1);
      expect(sector.openTestimonies.single.speaker, 'Rosa');
      expect(sector.issues, ['Basura']);
      expect(sector.waterTreatment?.untreatedPct, 60);
      expect(sector.rainfallEvent?.date, DateTime(2025, 3, 10));
      expect(sector.rainfallEvent?.litersPerSquareMeter, 76.6);
    });

    test('rechaza zonas y temas desconocidos', () {
      expect(
        () => sectorFromJson({..._sectorJson(), 'zoneId': 'oeste'}),
        throwsArgumentError,
      );
      expect(
        () => sectorFromJson({
          ..._sectorJson(),
          'topics': ['sequia'],
        }),
        throwsArgumentError,
      );
    });
  });
}
