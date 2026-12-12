import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/core_providers.dart';
import 'package:guardianes_del_rio/core/data/firebase/firebase_providers.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/features/water_quality/data/datasources/river_flow_firestore_datasource.dart';
import 'package:guardianes_del_rio/features/water_quality/data/repositories/firestore_river_flow_repository.dart';
import 'package:guardianes_del_rio/features/water_quality/data/repositories/geoglows_river_flow_repository.dart';
import 'package:guardianes_del_rio/features/water_quality/water_quality_providers.dart';
import 'package:mocktail/mocktail.dart';

class _MockFirestore extends Mock implements FirebaseFirestore {}

// El doble de Firestore no sabe fallar al escuchar: esta consulta sí.
// ignore: subtype_of_sealed_class
class _MockReaches extends Mock
    implements CollectionReference<Map<String, dynamic>> {}

final _start = DateTime(2026, 12, 12, 10);

/// `riverFlows/{tramo}` como lo escribe `flow_document()` del backend.
Map<String, Object?> _doc({int order = 0, Map<String, Object?>? changes}) => {
  'reachId': 'malacatos-centro',
  'riverId': 'malacatos',
  'label': 'río Malacatos (centro)',
  'sectorIds': ['A3', 'A4', 'B1'],
  'order': order,
  'times': [
    Timestamp.fromDate(_start),
    Timestamp.fromDate(_start.add(const Duration(hours: 3))),
  ],
  // Firestore devuelve un entero si el caudal no tiene decimales.
  'flows': [0.9, 1],
  'thresholds': {'watch': 21.8, 'warning': 30.6},
  'unit': 'm3/s',
  'source': 'geoglows',
  'modelled': true,
  'updatedAt': Timestamp.fromDate(_start.add(const Duration(minutes: 5))),
  ...?changes,
};

void main() {
  late FakeFirebaseFirestore firestore;

  setUp(() => firestore = FakeFirebaseFirestore());

  FirestoreRiverFlowRepository repository() =>
      FirestoreRiverFlowRepository(RiverFlowFirestoreDataSource(firestore));

  test('lee los tramos en su orden', () async {
    await firestore.doc('riverFlows/zamora-norte').set(_doc(order: 4));
    await firestore.doc('riverFlows/malacatos-centro').set(_doc(order: 1));

    final forecasts = await repository().watchForecasts().first;

    expect(
      [for (final forecast in forecasts) forecast.id],
      ['malacatos-centro', 'zamora-norte'],
    );
    final forecast = forecasts.first;
    expect(forecast.riverId, 'malacatos');
    expect(forecast.label, 'río Malacatos (centro)');
    expect(forecast.sectorIds, ['A3', 'A4', 'B1']);
    expect(
      [for (final point in forecast.points) point.at],
      [_start, _start.add(const Duration(hours: 3))],
    );
    expect([for (final point in forecast.points) point.flow], [0.9, 1.0]);
    expect((forecast.watchFlow, forecast.warningFlow), (21.8, 30.6));
    expect(forecast.updatedAt, _start.add(const Duration(minutes: 5)));
  });

  test('vuelve a emitir cuando la vigilancia guarda otra pasada', () async {
    final doc = firestore.doc('riverFlows/malacatos-centro');
    await doc.set(_doc());
    final currents = repository().watchForecasts().map(
      (forecasts) => forecasts.single.points.first.flow,
    );

    final expectation = expectLater(currents, emitsInOrder([0.9, 2.5]));
    await pumpEventQueue();
    await doc.set(
      _doc(
        changes: {
          'flows': [2.5, 3.1],
        },
      ),
    );
    await expectation;
  });

  for (final (name, changes) in <(String, Map<String, Object?>)>[
    ('sin umbrales', {'thresholds': null}),
    (
      'umbrales al revés',
      {
        'thresholds': {'watch': 30.6, 'warning': 21.8},
      },
    ),
    (
      'caudales de más',
      {
        'flows': [0.9, 1, 1.2],
      },
    ),
    (
      'un caudal en texto',
      {
        'flows': [0.9, 'mucho'],
      },
    ),
    ('sin fecha de consulta', {'updatedAt': null}),
  ]) {
    test('salta un documento mal formado: $name', () async {
      await firestore.doc('riverFlows/roto').set(_doc(changes: changes));
      await firestore.doc('riverFlows/bueno').set(_doc(order: 1));

      final forecasts = await repository().watchForecasts().first;

      expect([for (final forecast in forecasts) forecast.id], ['bueno']);
    });
  }

  test('un error de Firestore llega como Failure', () async {
    final reaches = _MockReaches();
    final broken = _MockFirestore();
    when(() => broken.collection('riverFlows')).thenReturn(reaches);
    when(() => reaches.orderBy('order')).thenReturn(reaches);
    when(() => reaches.limit(any())).thenReturn(reaches);
    when(reaches.snapshots).thenAnswer(
      (_) => Stream.error(
        FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
      ),
    );

    await expectLater(
      FirestoreRiverFlowRepository(RiverFlowFirestoreDataSource(broken))
          .watchForecasts(),
      emitsError(isA<NetworkFailure>()),
    );
  });

  // Qué fuente usa cada modo (ADR-0020 y ADR-0039).
  for (final (apiBaseUrl, firebase, server) in [
    ('http://10.0.2.2:8000', true, true),
    ('', true, false),
    ('http://10.0.2.2:8000', false, false),
  ]) {
    test(
      'API "${apiBaseUrl.isEmpty ? '-' : 'sí'}" y Firebase '
      '"${firebase ? 'sí' : 'no'}": ${server ? 'Firestore' : 'GEOGLOWS'}',
      () {
        final container = ProviderContainer(
          overrides: [
            apiBaseUrlProvider.overrideWithValue(apiBaseUrl),
            firebaseAvailableProvider.overrideWithValue(firebase),
            firestoreProvider.overrideWithValue(firestore),
          ],
        );
        addTearDown(container.dispose);

        expect(
          container.read(riverFlowRepositoryProvider),
          server
              ? isA<FirestoreRiverFlowRepository>()
              : isA<GeoglowsRiverFlowRepository>(),
        );
      },
    );
  }
}
