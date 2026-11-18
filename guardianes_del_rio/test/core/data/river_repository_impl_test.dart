import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/data/content/content_assets.dart';
import 'package:guardianes_del_rio/core/data/content/river_repository_impl.dart';
import 'package:guardianes_del_rio/core/domain/entities/sector.dart';
import 'package:guardianes_del_rio/core/domain/entities/zone.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';

/// Paquete de assets de prueba: entrega [files] y cuenta las lecturas.
final class _FakeBundle extends CachingAssetBundle {
  _FakeBundle(this.files);

  final Map<String, String> files;
  int reads = 0;

  @override
  Future<ByteData> load(String key) async {
    reads++;
    final text = files[key];
    if (text == null) throw StateError('No existe $key');
    return ByteData.sublistView(utf8.encode(text));
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) =>
      super.loadString(key, cache: false);
}

String _riverDoc(String id, int order) => jsonEncode({
  'id': id,
  'order': order,
  'name': id,
  'shortName': id,
  'summary': '',
  'funFact': '',
  'careTip': '',
  'moreInfo': '',
  'course': [],
});

String _sectorDoc(String id, String zoneId, int order) => jsonEncode({
  'id': id,
  'zoneId': zoneId,
  'order': order,
  'name': id,
  'shortName': id,
  'headline': '',
  'rivers': ['malacatos'],
  'location': {'lat': -4.0, 'lng': -79.2},
  'topics': ['flood'],
  'summary': '',
  'funFact': '',
  'careTip': '',
  'coverage': <String, bool>{},
});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('con el contenido real de assets/content/', () {
    late RiverRepositoryImpl repository;

    setUp(() => repository = RiverRepositoryImpl(ContentAssets(rootBundle)));

    test('trae los 3 ríos en orden y con su trazado', () async {
      final rivers = await repository.getRivers();

      expect(rivers.map((river) => river.id), [
        'malacatos',
        'zamora',
        'jipiro',
      ]);
      for (final river in rivers) {
        expect(river.course, isNotEmpty, reason: river.id);
        expect(river.course.first.length, greaterThan(1), reason: river.id);
        expect(river.lessonId, isNotNull, reason: river.id);
      }
    });

    test('trae los 13 sectores en el orden del recorrido', () async {
      final sectors = await repository.getSectors();

      expect(sectors.map((sector) => sector.id), [
        'A1',
        'A2',
        'A3',
        'A4',
        'B1',
        'B2',
        'B3',
        'C1',
        'C2',
        'C3',
        'C4',
        'C5',
        'C6',
      ]);
    });

    test('cada sector tiene lo que muestran el mapa y su ficha', () async {
      final rivers = {
        for (final river in await repository.getRivers()) river.id,
      };

      for (final sector in await repository.getSectors()) {
        expect(sector.shortName, isNotEmpty, reason: sector.id);
        expect(sector.summary, isNotEmpty, reason: sector.id);
        expect(sector.topics, isNotEmpty, reason: sector.id);
        expect(sector.coverage, hasLength(BasicService.values.length));
        expect(rivers, containsAll(sector.riverIds), reason: sector.id);
        expect(sector.location.lat, inInclusiveRange(-4.10, -3.88));
        expect(sector.location.lng, inInclusiveRange(-79.28, -79.15));
      }
    });

    test('filtra por río, por zona y por ambos', () async {
      Future<List<String>> ids({String? riverId, Zone? zone}) async => [
        for (final sector in await repository.getSectors(
          riverId: riverId,
          zone: zone,
        ))
          sector.id,
      ];

      expect(await ids(riverId: 'malacatos'), [
        'A1',
        'A2',
        'A3',
        'A4',
        'B1',
        'B2',
      ]);
      expect(await ids(riverId: 'jipiro'), ['C1', 'C3']);
      expect(await ids(zone: Zone.center), ['B1', 'B2', 'B3']);
      expect(await ids(riverId: 'zamora', zone: Zone.center), ['B2', 'B3']);
      expect(await ids(riverId: 'catamayo'), isEmpty);
    });

    test('lee los datos que solo traen algunos sectores', () async {
      final rain = (await repository.getSector('B2')).rainfallEvent;
      final water = (await repository.getSector('C6')).waterTreatment;

      expect(rain?.date, DateTime(2025, 3, 10));
      expect(rain?.litersPerSquareMeter, 76.6);
      expect(water?.treatedPct, 40);
      expect(water?.untreatedPct, 60);
    });

    test('un ID inexistente lanza NotFoundFailure', () async {
      await expectLater(
        repository.getRiver('catamayo'),
        throwsA(isA<NotFoundFailure>()),
      );
      await expectLater(
        repository.getSector('Z9'),
        throwsA(isA<NotFoundFailure>()),
      );
    });
  });

  const riversKey = 'assets/content/rivers.json';
  const sectorsKey = 'assets/content/sectors.json';

  test('ordena los ríos y el recorrido aunque el archivo venga mezclado', () async {
    final repository = RiverRepositoryImpl(
      ContentAssets(
        _FakeBundle({
          riversKey: '{"rivers": [${_riverDoc('b', 2)}, ${_riverDoc('a', 1)}]}',
          sectorsKey:
              '[${_sectorDoc('C1', 'norte', 1)}, ${_sectorDoc('A2', 'sur', 2)}, '
              '${_sectorDoc('B1', 'centro', 1)}, ${_sectorDoc('A1', 'sur', 1)}]',
        }),
      ),
    );

    expect((await repository.getRivers()).map((river) => river.id), ['a', 'b']);
    expect((await repository.getSectors()).map((sector) => sector.id), [
      'A1',
      'A2',
      'B1',
      'C1',
    ]);
  });

  group('cuando el contenido falla', () {
    const validRivers = '{"rivers": []}';

    test('un archivo que falta se convierte en ServerFailure', () async {
      final repository = RiverRepositoryImpl(
        ContentAssets(_FakeBundle({riversKey: validRivers})),
      );

      await expectLater(repository.getSectors(), throwsA(isA<ServerFailure>()));
    });

    test('un documento mal formado se convierte en ServerFailure', () async {
      final repository = RiverRepositoryImpl(
        ContentAssets(
          _FakeBundle({riversKey: validRivers, sectorsKey: '[{"id": "A1"}]'}),
        ),
      );

      await expectLater(repository.getRivers(), throwsA(isA<ServerFailure>()));
    });

    test('un fallo no se recuerda: el reintento vuelve a leer', () async {
      final bundle = _FakeBundle({riversKey: validRivers});
      final repository = RiverRepositoryImpl(ContentAssets(bundle));

      await expectLater(repository.getRivers(), throwsA(isA<ServerFailure>()));
      bundle.files[sectorsKey] = '[]';

      expect(await repository.getRivers(), isEmpty);
      expect(await repository.getSectors(), isEmpty);
    });

    test('lo que ya cargó no se vuelve a leer', () async {
      final bundle = _FakeBundle({riversKey: validRivers, sectorsKey: '[]'});
      final repository = RiverRepositoryImpl(ContentAssets(bundle));

      await repository.getRivers();
      final reads = bundle.reads;
      await repository.getSectors();

      expect(bundle.reads, reads);
    });
  });
}
