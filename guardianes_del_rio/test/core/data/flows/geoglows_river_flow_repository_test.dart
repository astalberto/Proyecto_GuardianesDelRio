import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/data/content/content_source.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/core/data/flows/geoglows_datasource.dart';
import 'package:guardianes_del_rio/core/data/flows/geoglows_river_flow_repository.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// La respuesta real que prueba el backend (3 de diciembre de 2026): los dos
/// tienen que entender lo mismo.
final _sample = File('../backend/tests/data/geoglows_forecast_620783441.json')
    .readAsStringSync();

/// Contenido empaquetado de verdad, leído del disco.
final class _PackagedContent implements ContentSource {
  @override
  Future<Object?> load(String name) async =>
      jsonDecode(File('assets/content/$name.json').readAsStringSync());
}

Map<String, Object?> _forecast({
  List<Object?> times = const ['2026-12-03T00:00:00+00:00'],
  List<Object?> flows = const [1.5],
  String units = 'cms',
}) => {
  'datetime': times,
  'flow_median': flows,
  'metadata': {
    'units': {'short': units},
  },
};

void main() {
  group('GeoglowsDataSource', () {
    test('entiende la misma respuesta real que el backend', () {
      final points = GeoglowsDataSource.parse(jsonDecode(_sample));

      expect(points, hasLength(6));
      expect(points.first, (at: DateTime.utc(2026, 12, 3), flow: 2.7));
      expect(points.last, (at: DateTime.utc(2026, 12, 3, 15), flow: 0.8));
    });

    test('ordena los puntos y salta los vacíos', () {
      final points = GeoglowsDataSource.parse(
        _forecast(
          times: const [
            '2026-12-03T06:00:00+00:00',
            '2026-12-03T00:00:00+00:00',
            '2026-12-03T03:00:00+00:00',
            '2026-12-03T09:00:00+00:00',
          ],
          flows: const [2, 1, '', null],
        ),
      );

      expect(points, [
        (at: DateTime.utc(2026, 12, 3), flow: 1.0),
        (at: DateTime.utc(2026, 12, 3, 6), flow: 2.0),
      ]);
    });

    for (final (name, json) in <(String, Object?)>[
      ('sin datos', const <String, Object?>{}),
      ('una lista', const <Object?>[]),
      ('solo huecos', _forecast(flows: const [''])),
      ('largos distintos', _forecast(flows: const [1, 2])),
      ('otra unidad', _forecast(units: 'cfs')),
      ('fecha sin huso', _forecast(times: const ['2026-12-03T00:00:00'])),
      ('fecha rota', _forecast(times: const ['ayer'])),
      ('caudal negativo', _forecast(flows: const [-1])),
      ('caudal absurdo', _forecast(flows: const [1e9])),
      ('caudal en texto', _forecast(flows: const ['1.5'])),
    ]) {
      test('rechaza una respuesta que no sirve: $name', () {
        expect(() => GeoglowsDataSource.parse(json), throwsFormatException);
      });
    }
  });

  group('GeoglowsRiverFlowRepository', () {
    final now = DateTime(2026, 12, 3, 10);

    GeoglowsRiverFlowRepository repository(
      Future<http.Response> Function(http.Request request) handler,
    ) => GeoglowsRiverFlowRepository(
      GeoglowsDataSource(
        client: MockClient(handler),
        timeout: const Duration(milliseconds: 50),
      ),
      _PackagedContent(),
      now: () => now,
    );

    test('pide los tramos que vigila el backend, sin datos de nadie', () async {
      final requests = <http.Request>[];
      final forecasts = await repository((request) async {
        requests.add(request);
        return http.Response(_sample, 200);
      }).watchForecasts().first;

      expect(
        [for (final forecast in forecasts) forecast.id],
        [
          'malacatos-sur',
          'malacatos-centro',
          'zamora-centro',
          'jipiro',
          'zamora-norte',
        ],
      );
      final center = forecasts[1];
      expect(center.riverId, 'malacatos');
      expect(center.label, 'río Malacatos (centro)');
      expect(center.sectorIds, ['A3', 'A4', 'B1']);
      expect((center.watchFlow, center.warningFlow), (21.8, 30.6));
      expect(center.points.first.flow, 2.7);
      expect(center.updatedAt, now);

      expect(
        requests[1].url.toString(),
        'https://geoglows.ecmwf.int/api/v2/forecast/620783441?format=json',
      );
      expect(requests[1].headers, isEmpty);
    });

    test('un tramo que falla no deja sin caudal a los demás', () async {
      final forecasts = await repository((request) async {
        if (request.url.path.endsWith('/620593550')) {
          return http.Response('Internal Server Error', 500);
        }
        return http.Response(_sample, 200);
      }).watchForecasts().first;

      expect(forecasts, hasLength(4));
      expect(
        forecasts.map((forecast) => forecast.id),
        isNot(contains('jipiro')),
      );
    });

    test('si no responde ninguno, es un problema de conexión', () async {
      await expectLater(
        repository((_) => throw http.ClientException('sin red'))
            .watchForecasts(),
        emitsError(isA<NetworkFailure>()),
      );
      await expectLater(
        repository(
          (_) => Future.delayed(
            const Duration(seconds: 1),
            () => http.Response(_sample, 200),
          ),
        ).watchForecasts(),
        emitsError(isA<NetworkFailure>()),
      );
    });

    // Eco-Datos y las alertas del modo local leen el mismo pronóstico
    // (ADR-0040): se pide una vez y se reusa media hora.
    test('reusa el pronóstico 30 minutos, pero no un error', () async {
      var clock = now;
      var requests = 0;
      var online = false;
      final repository = GeoglowsRiverFlowRepository(
        GeoglowsDataSource(
          client: MockClient((_) async {
            requests++;
            if (!online) throw http.ClientException('sin red');
            return http.Response(_sample, 200);
          }),
          timeout: const Duration(milliseconds: 50),
        ),
        _PackagedContent(),
        now: () => clock,
      );

      await expectLater(
        repository.watchForecasts(),
        emitsError(isA<NetworkFailure>()),
      );
      final failed = requests;

      online = true;
      final first = await repository.watchForecasts().first;
      expect(requests, greaterThan(failed), reason: 'el error no se guarda');
      final asked = requests;

      clock = now.add(const Duration(minutes: 29));
      expect(await repository.watchForecasts().first, same(first));
      expect(requests, asked);

      clock = now.add(GeoglowsRiverFlowRepository.reuseFor);
      final fresh = await repository.watchForecasts().first;
      expect(fresh, isNot(same(first)));
      expect(requests, greaterThan(asked));
    });

    test('si todos responden mal, el problema es del servicio', () async {
      await expectLater(
        repository((_) async => http.Response('<html>', 200)).watchForecasts(),
        emitsError(isA<ServerFailure>()),
      );
      await expectLater(
        repository((_) async => http.Response('', 503)).watchForecasts(),
        emitsError(isA<ServerFailure>()),
      );
    });
  });
}
