import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/core_providers.dart';
import 'package:guardianes_del_rio/core/domain/events/event_result.dart';
import 'package:guardianes_del_rio/core/domain/events/progress_event.dart';
import 'package:guardianes_del_rio/core/domain/repositories/progress_event_repository.dart';
import 'package:guardianes_del_rio/core/domain/usecases/informative_progress_usecases.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/features/home/home_providers.dart';
import 'package:guardianes_del_rio/features/rivers/rivers_providers.dart';
import 'package:guardianes_del_rio/features/water_quality/presentation/viewmodels/eco_data_viewmodel.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fake_session.dart';
import '../../helpers/fixtures.dart';

// Gotas XP por actividad informativa (ADR-0027): qué emite cada ViewModel al
// mostrar su contenido. Junta Inicio, las fichas y Eco-Datos porque los cuatro
// comparten los use cases de `core/`.

class _MockEvents extends Mock implements ProgressEventRepository {}

void main() {
  final now = DateTime(2026, 12, 3, 9);
  late _MockEvents events;

  setUpAll(() {
    registerFallbackValue(
      ProgressEvent.create(
        uid: 'x',
        type: ProgressEventType.lessonCompleted,
        refId: 'x',
        clientCreatedAt: now,
      ),
    );
  });

  setUp(() {
    events = _MockEvents();
    when(() => events.submit(any())).thenAnswer(
      (_) async => EventResult(
        status: EventStatus.processed,
        pointsAwarded: 10,
        totalPoints: 10,
        level: 1,
      ),
    );
  });

  ProviderContainer container() {
    final container = ProviderContainer(
      overrides: [
        riverRepositoryProvider.overrideWithValue(
          FakeRiverRepository(
            rivers: [
              testRiver('malacatos', 'Río Malacatos', highPriority: true),
              testRiver('zamora', 'Río Zamora', order: 2),
            ],
            sectors: [
              testSector('A1', 'El Capulí', highPriority: true),
              testSector('A2', 'Sin marca'),
            ],
          ),
        ),
        recordDailyVisitUseCaseProvider.overrideWithValue(
          RecordDailyVisitUseCase(
            events,
            const FakeSession(),
            clock: () => now,
          ),
        ),
        recordContentViewUseCaseProvider.overrideWithValue(
          RecordContentViewUseCase(
            events,
            const FakeSession(),
            clock: () => now,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  Future<List<String>> sentIds() async {
    await pumpEventQueue();
    final calls = verify(() => events.submit(captureAny()));
    return [for (final event in calls.captured) (event as ProgressEvent).id];
  }

  test('Inicio registra el ingreso del día', () async {
    final app = container();

    await app.read(homeViewModelProvider.future);

    expect(await sentIds(), ['u1_app_daily_login_20261203']);
  });

  test('la ficha de un río marcado registra su consulta', () async {
    final app = container();

    await app.read(riverDetailViewModelProvider('malacatos').future);

    expect(await sentIds(), ['u1_malacatos_content_viewed']);
  });

  test('la ficha de un río sin marca no emite nada', () async {
    final app = container();

    await app.read(riverDetailViewModelProvider('zamora').future);
    await pumpEventQueue();

    verifyNever(() => events.submit(any()));
  });

  test('el sector marcado cuenta como river_story; el otro no', () async {
    final app = container();

    await app.read(sectorDetailViewModelProvider('A1').future);
    await app.read(sectorDetailViewModelProvider('A2').future);

    expect(await sentIds(), ['u1_A1_content_viewed']);
  });

  test('Eco-Datos registra el río a la vista, también al cambiarlo', () async {
    final app = container();
    final rivers = await app.read(ecoDataViewModelProvider.future);

    app.read(ecoDataViewModelProvider.notifier)
      ..viewed(rivers.last.river)
      ..viewed(rivers.first.river);

    expect(await sentIds(), ['u1_eco-malacatos_content_viewed']);
  });

  test('si el envío falla, la ficha se muestra igual', () async {
    when(() => events.submit(any()))
        .thenThrow(const NetworkFailure('sin conexión'));
    final app = container();

    final detail = await app.read(
      riverDetailViewModelProvider('malacatos').future,
    );
    await pumpEventQueue();

    expect(detail.river.id, 'malacatos');
  });
}
