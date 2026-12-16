import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/entities/flood_alert.dart';
import 'package:guardianes_del_rio/core/domain/repositories/river_repository.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/core/domain/entities/river_flow.dart';
import 'package:guardianes_del_rio/core/domain/repositories/river_flow_repository.dart';
import 'package:guardianes_del_rio/features/water_quality/domain/entities/river_flow_overview.dart';
import 'package:guardianes_del_rio/features/water_quality/domain/usecases/watch_river_flows_usecase.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fake_river_flow_repository.dart';
import '../../helpers/fixtures.dart';

class _MockFlows extends Mock implements RiverFlowRepository {}

class _MockRivers extends Mock implements RiverRepository {}

final _now = DateTime(2026, 12, 12, 11, 55);

void main() {
  group('WatchRiverFlowsUseCase', () {
    Future<List<ReachFlow>> flowsOf(
      List<ReachForecast> forecasts, {
      RiverRepository? rivers,
    }) => WatchRiverFlowsUseCase(
      FakeRiverFlowRepository(forecasts),
      rivers ?? FakeRiverRepository(),
      now: () => _now,
    )().first;

    test('va del último punto que ya pasó a 3 días', () async {
      // 5 días cada 3 horas desde las 04:00: 04, 07, 10, 13...
      final [flow] = await flowsOf([
        testForecast(
          from: DateTime(2026, 12, 12, 4),
          flows: [for (var i = 0; i < 40; i++) i.toDouble()],
        ),
      ]);

      expect(flow.current.at, DateTime(2026, 12, 12, 10));
      expect(flow.current.flow, 2);
      expect(flow.points.last.at, DateTime(2026, 12, 15, 10));
      expect(flow.points, hasLength(25));
      expect(flow.now, _now);
    });

    test('si todavía no pasó ningún punto, empieza en el primero', () async {
      final [flow] = await flowsOf([
        testForecast(from: DateTime(2026, 12, 12, 13), flows: const [1, 2]),
      ]);

      expect(flow.current.at, DateTime(2026, 12, 12, 13));
    });

    test('un pronóstico que ya se acabó no se muestra', () async {
      final flows = await flowsOf([
        testForecast(
          id: 'viejo',
          from: DateTime(2026, 12, 9, 10),
          flows: List.filled(25, 1),
        ),
        testForecast(id: 'vacío', from: _now, flows: const []),
        testForecast(id: 'al-día', from: _now, flows: const [1, 1]),
      ]);

      expect([for (final flow in flows) flow.reach.id], ['al-día']);
    });

    test('pone el nombre corto de cada sector, o su ID', () async {
      final [flow] = await flowsOf(
        [
          testForecast(
            from: _now,
            flows: const [1, 1],
            sectorIds: const ['A3', 'X9'],
          ),
        ],
        rivers: FakeRiverRepository(
          sectors: [
            testSector('A3', 'Sector La Tebaida', shortName: 'Tebaida'),
          ],
        ),
      );

      expect(flow.sectorNames, ['Tebaida', 'X9']);
    });

    test('sin el catálogo de sectores, el caudal se muestra igual', () async {
      final rivers = _MockRivers();
      when(rivers.getSectors).thenThrow(const NetworkFailure());

      final [flow] = await flowsOf([
        testForecast(from: _now, flows: const [1, 1]),
      ], rivers: rivers);

      expect(flow.sectorNames, ['A3']);
    });

    test('propaga el Failure del repositorio', () async {
      final flows = _MockFlows();
      when(flows.watchForecasts)
          .thenAnswer((_) => Stream.error(const NetworkFailure()));

      await expectLater(
        WatchRiverFlowsUseCase(flows, FakeRiverRepository())(),
        emitsError(isA<NetworkFailure>()),
      );
    });
  });

  // La tarjeta del carrusel muestra un tramo por río (ADR-0040).
  group('RiverFlowOverview', () {
    ReachFlow reach(
      String id,
      List<double> flows, {
      String river = 'malacatos',
    }) => testReachFlow(
      testForecast(
        id: id,
        riverId: river,
        from: DateTime(2026, 12, 12, 10),
        flows: flows,
      ),
      now: _now,
    );

    test('muestra el tramo que más preocupa, nunca el más tranquilo', () {
      final calm = reach('malacatos-sur', const [1, 2, 3]);
      final closer = reach('malacatos-centro', const [1, 2, 18]);
      final watch = reach('malacatos-norte', const [1, 22, 3]);

      expect(RiverFlowOverview.of('malacatos', [calm, closer])?.lead, closer);
      expect(
        RiverFlowOverview.of('malacatos', [watch, closer, calm])?.lead,
        watch,
      );
      expect(
        RiverFlowOverview.of('malacatos', [calm, watch])?.level,
        FloodLevel.watch,
      );
      // El detalle empieza por el mismo tramo; los tranquilos siguen en orden.
      final calmToo = reach('malacatos-oeste', const [1, 2, 3]);
      expect(
        RiverFlowOverview.of('malacatos', [
          calm,
          calmToo,
          closer,
          watch,
        ])?.reaches,
        [watch, closer, calm, calmToo],
      );
    });

    test('un río sin tramos con pronóstico no tiene resumen', () {
      expect(
        RiverFlowOverview.of('jipiro', [
          reach('malacatos-sur', const [1, 2]),
        ]),
        isNull,
      );
    });

    test('un caudal enorme no tapa el nivel de otro tramo', () {
      // 25 m³/s en un tramo de umbrales altos sigue sin crecida; 22 m³/s en
      // el centro ya es vigilancia.
      final big = testReachFlow(
        testForecast(
          id: 'zamora-norte',
          riverId: 'zamora',
          from: DateTime(2026, 12, 12, 10),
          flows: const [25, 25],
          watchFlow: 1000,
          warningFlow: 2000,
        ),
        now: _now,
      );
      final watch = reach('zamora-centro', const [1, 22], river: 'zamora');

      expect(RiverFlowOverview.of('zamora', [big, watch])?.lead, watch);
    });
  });

  group('ReachFlow', () {
    ReachFlow of(List<double> flows, {DateTime? updatedAt}) => testReachFlow(
      testForecast(from: _now, flows: flows, updatedAt: updatedAt),
      now: _now,
    );

    test('el nivel se alcanza con el mismo caudal que crea la alerta', () {
      // 21.8 y 30.6 son los umbrales del tramo: el backend también usa >=.
      expect(of([1, 21.7]).level, isNull);
      expect(of([1, 21.8]).level, FloodLevel.watch);
      expect(of([1, 30.5]).level, FloodLevel.watch);
      expect(of([1, 30.6]).level, FloodLevel.warning);
    });

    test('el máximo es el primero si se repite', () {
      expect(of([1, 3, 2, 3]).peak.at, _now.add(const Duration(hours: 3)));
    });

    test('solo anuncia un cambio que se note frente a la vigilancia', () {
      // El 5 % de 21.8 es 1.09 m³/s. El vaivén diario no llega.
      expect(of([0.9, 1.2, 0.8]).trend, FlowTrend.steady);
      expect(of([0.9, 2.0, 0.8]).trend, FlowTrend.rising);
      expect(of([7.1, 5.0, 1.1]).trend, FlowTrend.falling);
      // Sube antes de bajar: importa la subida.
      expect(of([5.0, 9.0, 1.0]).trend, FlowTrend.rising);
    });

    test('está atrasado después de 12 horas sin consultarse', () {
      DateTime ago(int minutes) => _now.subtract(Duration(minutes: minutes));

      expect(of([1, 1], updatedAt: ago(12 * 60)).isStale, isFalse);
      expect(of([1, 1], updatedAt: ago(12 * 60 + 1)).isStale, isTrue);
    });

    test('resume cada día con su mínimo y su máximo', () {
      // 11:55, 14:55, 17:55, 20:55, 23:55 y 02:55 del día siguiente.
      final days = of([0.9, 1.2, 1.1, 0.8, 1.0, 0.7]).days;

      expect(
        [for (final day in days) day.day],
        [DateTime(2026, 12, 12), DateTime(2026, 12, 13)],
      );
      expect((days.first.min, days.first.max), (0.8, 1.2));
      expect((days.last.min, days.last.max), (0.7, 0.7));
    });
  });
}
