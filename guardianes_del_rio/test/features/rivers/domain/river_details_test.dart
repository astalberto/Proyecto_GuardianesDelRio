import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/entities/sector.dart';
import 'package:guardianes_del_rio/core/domain/entities/zone.dart';
import 'package:guardianes_del_rio/core/domain/repositories/river_repository.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/features/rivers/domain/river_details.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures.dart';

class _MockRiverRepository extends Mock implements RiverRepository {}

void main() {
  final catalog = FakeRiverRepository(
    sectors: [
      testSector(
        'A3',
        'La Tebaida',
        topics: const {SectorTopic.flood, SectorTopic.pollution},
        species: const [
          SectorSpecies(commonName: 'Sauce', kind: SpeciesKind.flora),
          SectorSpecies(commonName: 'Colibrí', kind: SpeciesKind.fauna),
          SectorSpecies(commonName: 'Aliso', kind: SpeciesKind.flora),
        ],
        testimonies: const [
          SectorTestimony(quote: 'Uno'),
          SectorTestimony(quote: 'Dos'),
        ],
      ),
      testSector(
        'B2',
        'Puerta de la Ciudad',
        zone: Zone.center,
        riverIds: const ['malacatos', 'zamora'],
        // La misma especie con otra capitalización cuenta una sola vez.
        species: const [
          SectorSpecies(commonName: 'SAUCE', kind: SpeciesKind.flora),
        ],
      ),
      testSector('C1', 'Parque Jipiro', riverIds: const ['zamora']),
    ],
  );

  group('GetRiverDetailUseCase', () {
    test('resume los sectores del río', () async {
      final detail = await GetRiverDetailUseCase(catalog)('malacatos');

      expect(detail.river.id, 'malacatos');
      expect(detail.sectors.map((sector) => sector.id), ['A3', 'B2']);
      expect(detail.allRivers, hasLength(2));
      expect(detail.speciesCount, 3);
      expect(detail.testimonyCount, 3);
      expect(detail.zones, {Zone.south, Zone.center});
      expect(detail.sectorsByTopic, {
        SectorTopic.flood: 2,
        SectorTopic.pollution: 1,
        SectorTopic.landslide: 0,
      });
    });

    test('un río sin sectores da totales en cero', () async {
      final detail = await GetRiverDetailUseCase(
        FakeRiverRepository(sectors: const []),
      )('malacatos');

      expect(detail.sectors, isEmpty);
      expect(detail.speciesCount, 0);
      expect(detail.testimonyCount, 0);
      expect(detail.zones, isEmpty);
    });

    test('un río inexistente lanza NotFoundFailure', () async {
      await expectLater(
        GetRiverDetailUseCase(catalog)('catamayo'),
        throwsA(isA<NotFoundFailure>()),
      );
    });

    test('propaga el Failure de los sectores', () async {
      final repository = _MockRiverRepository();
      when(() => repository.getRiver('malacatos'))
          .thenAnswer((_) async => testRiver('malacatos', 'Río Malacatos'));
      when(() => repository.getSectors(riverId: 'malacatos'))
          .thenAnswer((_) => Future.error(const NetworkFailure()));

      await expectLater(
        GetRiverDetailUseCase(repository)('malacatos'),
        throwsA(isA<NetworkFailure>()),
      );
    });
  });

  group('GetSectorDetailUseCase', () {
    test('trae el sector con todos los ríos que lo tocan', () async {
      final detail = await GetSectorDetailUseCase(catalog)('B2');

      expect(detail.sector.id, 'B2');
      expect(detail.rivers.map((river) => river.id), ['malacatos', 'zamora']);
    });

    test('un sector inexistente lanza NotFoundFailure', () async {
      await expectLater(
        GetSectorDetailUseCase(catalog)('Z9'),
        throwsA(isA<NotFoundFailure>()),
      );
    });

    test('falla si el sector apunta a un río que no existe', () async {
      final broken = FakeRiverRepository(
        sectors: [
          testSector('A1', 'Capulí', riverIds: const ['catamayo']),
        ],
      );

      await expectLater(
        GetSectorDetailUseCase(broken)('A1'),
        throwsA(isA<NotFoundFailure>()),
      );
    });
  });
}
