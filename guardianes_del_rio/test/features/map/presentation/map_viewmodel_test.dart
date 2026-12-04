import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/core_providers.dart';
import 'package:guardianes_del_rio/core/domain/entities/sector.dart';
import 'package:guardianes_del_rio/core/domain/repositories/river_repository.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/core/domain/entities/report_category.dart';
import 'package:guardianes_del_rio/features/map/domain/public_report.dart';
import 'package:guardianes_del_rio/features/map/map_providers.dart';
import 'package:guardianes_del_rio/features/map/presentation/viewmodels/map_viewmodel.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/fixtures.dart';

class _MockRiverRepository extends Mock implements RiverRepository {}

final class _Reports implements PublicReportRepository {
  const _Reports(this.reports);

  final List<PublicReport> reports;

  @override
  Future<List<PublicReport>> getApproved() async => reports;
}

void main() {
  late ProviderContainer container;

  ProviderContainer containerWith(
    RiverRepository repository, {
    List<PublicReport> reports = const [],
  }) => ProviderContainer.test(
    overrides: [
      riverRepositoryProvider.overrideWithValue(repository),
      publicReportRepositoryProvider.overrideWithValue(_Reports(reports)),
    ],
    retry: (_, _) => null,
  );

  MapViewModel viewModel() => container.read(mapViewModelProvider.notifier);
  MapUiState state() => container.read(mapViewModelProvider).requireValue;

  setUp(() async {
    container = containerWith(
      FakeRiverRepository(
        sectors: [
          testSector('A3', 'La Tebaida'),
          testSector(
            'C1',
            'Parque Jipiro',
            riverIds: const ['zamora'],
            topics: const {SectorTopic.pollution},
          ),
        ],
      ),
    );
    await container.read(mapViewModelProvider.future);
  });

  test('arranca con el contenido, sin filtro y sin nada elegido', () {
    expect(state().content.sectors, hasLength(2));
    expect(state().topic, isNull);
    expect(state().hasSelection, isFalse);
    expect(state().emphasizedIds, isNull, reason: 'Sin filtro no se atenúa');
    expect(state().visibleSectors, hasLength(2));
  });

  test('el filtro Reportes resalta solo los sectores con reportes '
      'aprobados (ADR-0035)', () async {
    container = containerWith(
      FakeRiverRepository(
        sectors: [
          testSector('A3', 'La Tebaida'),
          testSector('C1', 'Parque Jipiro', riverIds: const ['zamora']),
        ],
      ),
      reports: [
        PublicReport(
          category: ReportCategory.trash,
          sectorId: 'C1',
          resolved: false,
          updatedAt: DateTime(2026, 12, 3),
        ),
      ],
    );
    await container.read(mapViewModelProvider.future);
    viewModel().selectSector('A3');

    viewModel().showReports();

    expect(state().reportsOnly, isTrue);
    expect(state().topic, isNull);
    expect(state().emphasizedIds, {'C1'});
    expect(state().selectedSectorId, isNull, reason: 'A3 no tiene reportes');

    viewModel().setTopic(SectorTopic.pollution);
    expect(state().reportsOnly, isFalse);
  });

  test('elegir un sector reemplaza al río elegido, y al revés', () {
    viewModel().selectRiver('zamora');
    expect(state().selectedRiver?.id, 'zamora');

    viewModel().selectSector('A3');
    expect(state().selectedSector?.id, 'A3');
    expect(state().selectedRiverId, isNull);

    viewModel().selectRiver('malacatos');
    expect(state().selectedSectorId, isNull);
    expect(state().hasSelection, isTrue);
  });

  test('un ID desconocido no se resuelve a ningún sector ni río', () {
    viewModel().selectSector('Z9');
    expect(state().selectedSector, isNull);

    viewModel().selectRiver('catamayo');
    expect(state().selectedRiver, isNull);
  });

  test('cerrar la selección conserva el filtro', () {
    viewModel()
      ..setTopic(SectorTopic.flood)
      ..selectSector('A3')
      ..clearSelection();

    expect(state().hasSelection, isFalse);
    expect(state().topic, SectorTopic.flood);
  });

  test('el filtro resalta solo los sectores con ese tema', () {
    viewModel().setTopic(SectorTopic.pollution);

    expect(state().emphasizedIds, {'C1'});
    expect(state().visibleSectors.map((sector) => sector.id), ['C1']);
  });

  test('el filtro conserva el sector elegido si tiene ese tema', () {
    viewModel()
      ..selectSector('A3')
      ..setTopic(SectorTopic.flood);

    expect(state().selectedSectorId, 'A3');
  });

  test('el filtro quita el sector elegido si no tiene ese tema', () {
    viewModel()
      ..selectSector('A3')
      ..setTopic(SectorTopic.pollution);

    expect(state().selectedSectorId, isNull);
    expect(state().topic, SectorTopic.pollution);
  });

  test('el filtro conserva el río elegido', () {
    viewModel()
      ..selectRiver('zamora')
      ..setTopic(SectorTopic.landslide);

    expect(state().selectedRiverId, 'zamora');
  });

  test('quitar el filtro conserva el sector elegido', () {
    viewModel()
      ..setTopic(SectorTopic.flood)
      ..selectSector('A3')
      ..setTopic(null);

    expect(state().selectedSectorId, 'A3');
    expect(state().emphasizedIds, isNull);
  });

  test('expone el error del catálogo y no acepta acciones sin datos', () async {
    final repository = _MockRiverRepository();
    when(repository.getRivers)
        .thenAnswer((_) => Future.error(const NetworkFailure()));
    container = containerWith(repository);

    await expectLater(
      container.read(mapViewModelProvider.future),
      throwsA(isA<NetworkFailure>()),
    );

    viewModel().selectSector('A3');
    expect(
      container.read(mapViewModelProvider),
      isA<AsyncError<MapUiState>>(),
      reason: 'Elegir algo no debe tapar el error',
    );
  });
}
