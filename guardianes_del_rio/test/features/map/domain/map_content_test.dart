import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/entities/sector.dart';
import 'package:guardianes_del_rio/core/domain/repositories/river_repository.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/core/domain/entities/report_category.dart';
import 'package:guardianes_del_rio/features/map/domain/map_content.dart';
import 'package:guardianes_del_rio/features/map/domain/public_report.dart';
import 'package:guardianes_del_rio/features/map/presentation/viewmodels/map_viewmodel.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures.dart';

class _MockRiverRepository extends Mock implements RiverRepository {}

final class _Reports implements PublicReportRepository {
  _Reports([this.reports = const [], this.fails = false]);

  final List<PublicReport> reports;
  final bool fails;

  @override
  Future<List<PublicReport>> getApproved() async {
    if (fails) throw const NetworkFailure();
    return reports;
  }
}

PublicReport _report(String sectorId, {bool resolved = false}) => PublicReport(
  category: ReportCategory.trash,
  sectorId: sectorId,
  resolved: resolved,
  updatedAt: DateTime(2026, 12, 3),
);

void main() {
  group('GetMapContentUseCase', () {
    test('reúne los ríos y los sectores del catálogo', () async {
      final content = await GetMapContentUseCase(
        FakeRiverRepository(),
        _Reports(),
      )();

      expect(content.rivers.map((river) => river.id), ['malacatos', 'zamora']);
      expect(content.sectors.map((sector) => sector.id), ['A3', 'C1']);
    });

    test('trae la capa de reportes; si falla, el mapa sale sin ella', () async {
      final withReports = await GetMapContentUseCase(
        FakeRiverRepository(),
        _Reports([_report('A3'), _report('A3', resolved: true)]),
      )();
      final withoutReports = await GetMapContentUseCase(
        FakeRiverRepository(),
        _Reports(const [], true),
      )();

      expect(withReports.reportsOf('A3'), hasLength(2));
      expect(withReports.sectorsWithReports.map((s) => s.id), ['A3']);
      expect(withoutReports.reports, isEmpty);
      expect(withoutReports.sectors, isNotEmpty);
    });

    test('propaga el Failure de los ríos', () async {
      final repository = _MockRiverRepository();
      when(repository.getRivers)
          .thenAnswer((_) => Future.error(const NetworkFailure()));

      await expectLater(
        GetMapContentUseCase(repository, _Reports())(),
        throwsA(isA<NetworkFailure>()),
      );
    });

    test('propaga el Failure de los sectores', () async {
      final repository = _MockRiverRepository();
      when(repository.getRivers).thenAnswer((_) async => []);
      when(repository.getSectors)
          .thenAnswer((_) => Future.error(const ServerFailure()));

      await expectLater(
        GetMapContentUseCase(repository, _Reports())(),
        throwsA(isA<ServerFailure>()),
      );
    });
  });

  group('MapContent', () {
    final content = MapContent(
      rivers: [
        testRiver('malacatos', 'Río Malacatos'),
        testRiver('zamora', 'Río Zamora'),
      ],
      sectors: [
        testSector('A3', 'La Tebaida'),
        testSector(
          'B2',
          'Puerta de la Ciudad',
          riverIds: const ['malacatos', 'zamora'],
          topics: const {SectorTopic.flood, SectorTopic.pollution},
        ),
        testSector(
          'C1',
          'Parque Jipiro',
          riverIds: const ['zamora'],
          topics: const {SectorTopic.landslide},
        ),
      ],
    );

    test('busca por ID y devuelve null si no existe', () {
      expect(content.riverById('zamora')?.name, 'Río Zamora');
      expect(content.riverById('catamayo'), isNull);
      expect(content.sectorById('B2')?.name, 'Puerta de la Ciudad');
      expect(content.sectorById('Z9'), isNull);
    });

    test('sin tema muestra todos; con tema, solo los que lo documentan', () {
      expect(content.sectorsFor(null), hasLength(3));
      expect(content.sectorsFor(SectorTopic.pollution).map((s) => s.id), [
        'B2',
      ]);
      expect(content.sectorsFor(SectorTopic.flood).map((s) => s.id), [
        'A3',
        'B2',
      ]);
    });

    test(
      'con "Inundación" y una alerta vigente, resalta los sectores en alerta',
      () {
        final flood = MapUiState(
          content: content,
          topic: SectorTopic.flood,
          alertSectorIds: const {'B2'},
        );
        expect(flood.showsFloodAlert, isTrue);
        expect(flood.emphasizedIds, {'B2'});
        // Otro filtro, o ninguna alerta: el filtro de siempre.
        expect(
          MapUiState(
            content: content,
            topic: SectorTopic.pollution,
            alertSectorIds: const {'B2'},
          ).showsFloodAlert,
          isFalse,
        );
        expect(
          MapUiState(content: content, topic: SectorTopic.flood).emphasizedIds,
          {'A3', 'B2'},
        );
      },
    );

    test('un sector puede pertenecer a dos ríos', () {
      expect(content.sectorsOfRiver('malacatos').map((s) => s.id), [
        'A3',
        'B2',
      ]);
      expect(content.sectorsOfRiver('zamora').map((s) => s.id), ['B2', 'C1']);
      expect(content.sectorsOfRiver('catamayo'), isEmpty);
    });

    test('sus listas no se pueden modificar desde afuera', () {
      expect(() => content.rivers.clear(), throwsUnsupportedError);
      expect(() => content.sectors.clear(), throwsUnsupportedError);
    });
  });
}
