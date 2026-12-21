import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/core_providers.dart';
import 'package:guardianes_del_rio/core/data/alerts/firestore_flood_alert_repository.dart';
import 'package:guardianes_del_rio/core/data/alerts/flood_alert_firestore_datasource.dart';
import 'package:guardianes_del_rio/core/data/alerts/forecast_flood_alert_repository.dart';
import 'package:guardianes_del_rio/core/domain/entities/flood_alert.dart';
import 'package:guardianes_del_rio/core/domain/entities/river_flow.dart';
import 'package:guardianes_del_rio/core/domain/entities/zone.dart';
import 'package:guardianes_del_rio/core/domain/repositories/external_link_repository.dart';
import 'package:guardianes_del_rio/core/domain/repositories/flood_alert_repository.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';
import 'package:guardianes_del_rio/core/domain/usecases/flood_alert_usecases.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/core/utils/formatters.dart';
import 'package:guardianes_del_rio/core/widgets/flood_alert_widgets.dart';
import 'package:guardianes_del_rio/core/widgets/gdr_common.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/fake_river_flow_repository.dart';
import '../helpers/fixtures.dart';
import '../helpers/pump_app.dart';

// Las alertas de crecida viven en `core/` (ADR-0037): las muestran Eco-Datos,
// Inicio y el mapa.

final _now = DateTime(2026, 12, 3, 15);

String _hhmm(DateTime date) =>
    '${date.hour.toString().padLeft(2, '0')}:'
    '${date.minute.toString().padLeft(2, '0')}';

FloodAlert _alert(
  String id, {
  FloodLevel level = FloodLevel.warning,
  DateTime? createdAt,
  DateTime? expiresAt,
  List<String> sectorIds = const ['A3', 'X9'],
}) => FloodAlert(
  id: id,
  riverId: 'malacatos',
  label: 'río Malacatos (centro)',
  level: level,
  peakFlow: 31.25,
  peakAt: DateTime(2026, 12, 4, 19),
  createdAt: createdAt ?? _now,
  expiresAt: expiresAt ?? DateTime(2026, 12, 5, 7),
  sectorIds: sectorIds,
);

/// Una advertencia oficial del INAMHI, como la del 1 de diciembre (ADR-0032).
FloodAlert _official(
  String id, {
  DateTime? expiresAt,
  List<String> sectorIds = const ['A3'],
  String? instruction,
  Uri? url,
}) => FloodAlert(
  id: id,
  source: FloodAlertSource.official,
  label: 'Lluvias y tormentas eléctricas',
  level: FloodLevel.warning,
  startsAt: DateTime(2026, 12, 1, 19),
  issuer: 'INAMHI',
  instruction: instruction,
  url: url,
  createdAt: _now.subtract(const Duration(hours: 1)),
  expiresAt: expiresAt ?? DateTime(2026, 12, 4, 19),
  sectorIds: sectorIds,
);

class _MockAlerts extends Mock implements FloodAlertRepository {}

final class _FixedAlerts implements FloodAlertRepository {
  _FixedAlerts(this.alerts);

  final List<FloodAlert> alerts;

  @override
  Stream<List<FloodAlert>> watchSince(DateTime since) => Stream.value(alerts);
}

final class _Links implements ExternalLinkRepository {
  final List<Uri> opened = [];

  @override
  Future<bool> open(Uri uri) async {
    opened.add(uri);
    return true;
  }
}

Future<void> _pumpBlock(
  WidgetTester tester,
  List<FloodAlert> alerts, {
  ExternalLinkRepository? links,
  VoidCallback? onManageNotices,
}) => pumpScreen(
  tester,
  GdrScreen(
    children: [
      const ActiveFloodAlertBanner(),
      FloodAlertsBlock(onManageNotices: onManageNotices),
    ],
  ),
  overrides: [
    riverRepositoryProvider.overrideWithValue(FakeRiverRepository()),
    floodAlertRepositoryProvider.overrideWithValue(_FixedAlerts(alerts)),
    if (links != null) externalLinkRepositoryProvider.overrideWithValue(links),
  ],
);

void main() {
  setUpAll(() => registerFallbackValue(DateTime(2000)));

  group('WatchRecentFloodAlertsUseCase', () {
    test(
      'pide los últimos 7 días, ordena y pone el nombre corto del sector',
      () async {
        final alerts = _MockAlerts();
        when(() => alerts.watchSince(any())).thenAnswer(
          (_) => Stream.value([
            _alert('viejo', createdAt: _now.subtract(const Duration(days: 2))),
            _alert('nuevo'),
          ]),
        );
        final useCase = WatchRecentFloodAlertsUseCase(
          alerts,
          FakeRiverRepository(
            sectors: [
              testSector('A3', 'Sector La Tebaida', shortName: 'La Tebaida'),
            ],
          ),
          now: () => _now,
        );

        final result = await useCase().first;

        verify(() => alerts.watchSince(_now.subtract(recentAlertsWindow)));
        expect([for (final a in result) a.id], ['nuevo', 'viejo']);
        // Un sector desconocido se muestra con su ID.
        expect(result.first.sectorNames, ['La Tebaida', 'X9']);
        // Vigente según el reloj del use case: expira el 5 a las 07:00.
        expect(result.first.active, isTrue);
      },
    );

    test('un error al leer llega como Failure', () async {
      final alerts = _MockAlerts();
      when(() => alerts.watchSince(any()))
          .thenAnswer((_) => Stream.error(const NetworkFailure()));
      final useCase = WatchRecentFloodAlertsUseCase(
        alerts,
        FakeRiverRepository(),
      );

      await expectLater(useCase(), emitsError(isA<NetworkFailure>()));
    });
  });

  test(
    'una alerta vigente se apaga al vencer, aunque Firestore no cambie',
    () async {
      var clock = _now;
      final delays = <Duration>[];
      void Function()? fire;
      final source = StreamController<List<FloodAlert>>();
      addTearDown(source.close);
      final alerts = _MockAlerts();
      when(() => alerts.watchSince(any())).thenAnswer((_) => source.stream);
      final useCase = WatchRecentFloodAlertsUseCase(
        alerts,
        FakeRiverRepository(),
        now: () => clock,
        timer: (delay, callback) {
          delays.add(delay);
          fire = callback;
          return Timer(const Duration(days: 1), () {});
        },
      );
      final results = <List<FloodAlert>>[];
      final subscription = useCase().listen(results.add);
      addTearDown(subscription.cancel);
      await pumpEventQueue();

      source.add([_alert('a', expiresAt: _now.add(const Duration(hours: 2)))]);
      await pumpEventQueue();
      expect(results.single.single.active, isTrue);
      expect(delays, [const Duration(hours: 2)]);

      clock = _now.add(const Duration(hours: 2));
      fire!();
      await pumpEventQueue();
      expect(results.last.single.active, isFalse);
      expect(delays, hasLength(1), reason: 'nada más que vencer');
    },
  );

  test('el mapa resalta solo los sectores de las alertas vigentes', () {
    final alerts = [
      _alert(
        'vigente',
        sectorIds: const ['A3', 'B1'],
      ).annotated(const [], _now),
      _alert(
        'terminó',
        expiresAt: _now.subtract(const Duration(hours: 1)),
        sectorIds: const ['C1'],
      ).annotated(const [], _now),
    ];

    expect(activeFloodSectorIds(alerts), {'A3', 'B1'});
  });

  test('la zona de una alerta sale de la letra de sus sectores', () {
    expect(zoneOfSector('A3'), Zone.south);
    expect(zoneOfSector('B1'), Zone.center);
    expect(zoneOfSector('C6'), Zone.north);
    expect(zoneOfSector('X9'), isNull);
    expect(zoneOfSector('c2'), Zone.north, reason: 'como el backend');
    expect(_alert('a', sectorIds: const ['C1', 'A2', 'X9']).zones, [
      Zone.south,
      Zone.north,
    ]);
  });

  // Sin backend, la app saca las alertas del pronóstico (ADR-0040).
  group('ForecastFloodAlertRepository', () {
    Future<List<FloodAlert>> alertsOf(List<ReachForecast> forecasts) =>
        ForecastFloodAlertRepository(
          FakeRiverFlowRepository(forecasts),
          now: () => _now,
        ).watchSince(_now.subtract(const Duration(days: 7))).first;

    /// Un punto cada 3 horas desde una hora antes de [_now].
    ReachForecast rising(
      List<double> flows, {
      String id = 'malacatos-centro',
    }) => testForecast(
      id: id,
      from: _now.subtract(const Duration(hours: 1)),
      flows: flows,
    );

    test(
      'una crecida pronosticada da la alerta del tramo, como el backend',
      () async {
        final [alert] = await alertsOf([
          rising(const [12, 18, 26, 34, 28, 20]),
        ]);

        // El máximo, 34 m³/s, pasa a las 23:00 y supera los 30.6 de la alerta.
        expect(alert.id, '20261203_malacatos-centro_warning');
        expect(alert.source, FloodAlertSource.forecast);
        expect(alert.level, FloodLevel.warning);
        expect(alert.riverId, 'malacatos');
        expect(alert.label, 'río Malacatos (centro)');
        expect(alert.peakFlow, 34);
        expect(alert.peakAt, DateTime(2026, 12, 3, 23));
        expect(alert.expiresAt, DateTime(2026, 12, 4, 11));
        expect(alert.sectorIds, ['A3']);
        expect(alert.isActiveAt(_now), isTrue);
      },
    );

    test('distingue la vigilancia y calla en un día tranquilo', () async {
      final alerts = await alertsOf([
        rising(const [5, 22.4, 10]),
        rising(const [0.9, 1.2, 0.8], id: 'jipiro'),
      ]);

      expect(alerts.map((alert) => (alert.label, alert.level)), [
        ('río Malacatos (centro)', FloodLevel.watch),
      ]);
    });

    test('solo mira las próximas 72 horas', () async {
      final alerts = await alertsOf([
        // 40 m³/s dentro de 74 horas: todavía no es una alerta.
        rising([for (var i = 0; i < 26; i++) i == 25 ? 40 : 2]),
      ]);

      expect(alerts, isEmpty);
    });

    test('sin pronóstico no inventa que no hay alertas', () async {
      await expectLater(
        ForecastFloodAlertRepository(
          FakeRiverFlowRepository(null, const NetworkFailure()),
        ).watchSince(_now),
        emitsError(isA<NetworkFailure>()),
      );
    });

    testWidgets('en el modo local, Inicio avisa con el río y su peligro', (
      tester,
    ) async {
      await pumpGuardianesApp(
        tester,
        location: AppRoutes.home,
        flows: FakeRiverFlowRepository([
          testForecast(
            from: DateTime.now().subtract(const Duration(hours: 1)),
            flows: const [12, 18, 26, 34, 28, 20],
          ),
        ]),
      );

      expect(find.text('Alerta de crecida: peligro alto'), findsOneWidget);
      expect(
        find.bySemanticsLabel(
          RegExp(
            '^Alerta de crecida: peligro alto. Río Malacatos \\(centro\\)',
          ),
        ),
        findsOneWidget,
      );
    });
  });

  group('FirestoreFloodAlertRepository', () {
    test('lee las alertas recientes y salta las mal formadas', () async {
      final firestore = FakeFirebaseFirestore();
      Map<String, Object?> doc(String level, DateTime createdAt) => {
        'riverId': 'jipiro',
        'label': 'río Jipiro',
        'level': level,
        'peakFlow': 31,
        'peakAt': Timestamp.fromDate(DateTime(2026, 12, 4, 19)),
        'createdAt': Timestamp.fromDate(createdAt),
        'expiresAt': Timestamp.fromDate(DateTime(2026, 12, 5, 7)),
        'sectorIds': ['C1'],
        'source': 'geoglows',
      };
      await firestore
          .doc('alerts/20261203_jipiro_warning')
          .set(doc('warning', _now));
      await firestore
          .doc('alerts/20261203_jipiro_raro')
          .set(doc('enorme', _now));
      await firestore.doc('alerts/sin-forma').set({'level': 'watch'});
      await firestore
          .doc('alerts/20261101_jipiro_watch')
          .set(doc('watch', DateTime(2026, 11, 1)));
      final repository = FirestoreFloodAlertRepository(
        FloodAlertFirestoreDataSource(firestore),
      );

      final alerts = await repository
          .watchSince(_now.subtract(recentAlertsWindow))
          .first;

      expect(alerts, hasLength(1));
      final alert = alerts.single;
      expect(alert.id, '20261203_jipiro_warning');
      expect(alert.level, FloodLevel.warning);
      expect(alert.peakFlow, 31.0);
      expect(alert.sectorIds, ['C1']);
      expect(alert.source, FloodAlertSource.forecast);
    });

    test(
      'lee las advertencias del INAMHI y salta un origen desconocido',
      () async {
        final firestore = FakeFirebaseFirestore();
        Map<String, Object?> doc(String source) => {
          'source': source,
          'official': true,
          'label': 'Lluvias y tormentas eléctricas',
          'level': 'warning',
          'severity': 'Severe',
          'issuer': 'INAMHI',
          'startsAt': Timestamp.fromDate(DateTime(2026, 12, 1, 19)),
          'expiresAt': Timestamp.fromDate(DateTime(2026, 12, 4, 19)),
          'createdAt': Timestamp.fromDate(_now),
          'sectorIds': ['A3', 'B2'],
          'instruction': '  Evite cruzar ríos y quebradas.  ',
          'url': 'https://www.inamhi.gob.ec/boletin.pdf',
        };
        await firestore
            .doc('alerts/20261201_inamhi_warning')
            .set(doc('inamhi'));
        await firestore.doc('alerts/20261201_otro_warning').set(doc('otro'));
        final repository = FirestoreFloodAlertRepository(
          FloodAlertFirestoreDataSource(firestore),
        );

        final alerts = await repository
            .watchSince(_now.subtract(recentAlertsWindow))
            .first;

        final alert = alerts.single;
        expect(alert.id, '20261201_inamhi_warning');
        expect(alert.isOfficial, isTrue);
        expect(alert.issuer, 'INAMHI');
        expect(alert.startsAt, DateTime(2026, 12, 1, 19));
        expect(alert.peakFlow, isNull);
        expect(alert.sectorIds, ['A3', 'B2']);
        expect(alert.instruction, 'Evite cruzar ríos y quebradas.');
        expect(alert.url, Uri.parse('https://www.inamhi.gob.ec/boletin.pdf'));
      },
    );

    test('un enlace que no es https no se guarda', () async {
      final firestore = FakeFirebaseFirestore();
      await firestore.doc('alerts/20261201_inamhi_warning').set({
        'source': 'inamhi',
        'label': 'Lluvias',
        'level': 'warning',
        'expiresAt': Timestamp.fromDate(DateTime(2026, 12, 4, 19)),
        'createdAt': Timestamp.fromDate(_now),
        'url': 'http://inseguro.example/boletin.pdf',
      });
      final repository = FirestoreFloodAlertRepository(
        FloodAlertFirestoreDataSource(firestore),
      );

      final alert =
          (await repository.watchSince(_now.subtract(recentAlertsWindow)).first)
              .single;

      expect(alert.url, isNull);
      expect(alert.instruction, isNull);
    });
  });

  group('FloodAlertsBlock', () {
    testWidgets('muestra cada alerta con su origen, nivel y vigencia', (
      tester,
    ) async {
      final officialUntil = DateTime.now().add(const Duration(days: 1));
      await _pumpBlock(tester, [
        _alert(
          '20261203_malacatos-centro_warning',
          expiresAt: DateTime.now().add(const Duration(hours: 6)),
        ),
        _official('20261201_inamhi_warning', expiresAt: officialUntil),
      ]);

      expect(find.text('2 vigentes'), findsOneWidget);
      await scrollTo(tester, find.text('Río Malacatos (centro)'));
      expect(find.text('Alerta'), findsNWidgets(2));
      expect(find.text('Vigente'), findsNWidgets(2));
      expect(find.text('Pronóstico'), findsOneWidget);
      expect(
        find.textContaining(
          'Peligro alto: el pronóstico llega a 31.3 m³/s el 4 de diciembre',
        ),
        findsOneWidget,
      );
      expect(find.text('Sectores cercanos: La Tebaida, X9.'), findsOneWidget);

      // La advertencia del INAMHI dice que es oficial, su plazo y qué cubre.
      await scrollTo(tester, find.text('Lluvias y tormentas eléctricas'));
      expect(find.text('Oficial · INAMHI'), findsOneWidget);
      expect(
        find.text(
          'Peligro alto. Advertencia desde el 1 de diciembre de 2026 a las '
          '19:00 hasta el '
          '${formatLongDate(officialUntil)} a '
          'las ${_hhmm(officialUntil)}.',
        ),
        findsOneWidget,
      );
      expect(find.text('Cubre: La Tebaida.'), findsOneWidget);

      // Qué hacer y el 911 van una sola vez, no en cada alerta (E-12).
      await scrollTo(tester, find.text(FloodSafetyBox.title));
      expect(find.text(FloodSafetyBox.title), findsOneWidget);
      expect(find.text('Llamar al 911'), findsOneWidget);
      // De dónde sale cada alerta va plegado (ADR-0041), pero se puede leer.
      expect(find.textContaining('CC BY 4.0'), findsNothing);
      await scrollAndTap(tester, find.text('¿De dónde salen las alertas?'));
      expect(find.textContaining('CC BY 4.0'), findsOneWidget);
    });

    testWidgets('sin alertas lo dice y enlaza los avisos', (tester) async {
      var opened = 0;
      await _pumpBlock(tester, const [], onManageNotices: () => opened++);

      expect(find.text('Sin alertas en los últimos 7 días'), findsOneWidget);
      // Sin una vigente, Inicio y el mapa no muestran el aviso.
      expect(find.textContaining('de crecida:'), findsNothing);
      await scrollAndTap(
        tester,
        find.text('Recibir los avisos en tu teléfono →'),
      );
      expect(opened, 1);
    });

    testWidgets('en la pestaña de un río muestra las suyas y las de toda la '
        'ciudad, sin repetir qué hacer (E-13)', (tester) async {
      await pumpScreen(
        tester,
        const GdrScreen(
          children: [FloodAlertsBlock(riverId: 'zamora', inTab: true)],
        ),
        overrides: [
          riverRepositoryProvider.overrideWithValue(FakeRiverRepository()),
          floodAlertRepositoryProvider.overrideWithValue(
            _FixedAlerts([_alert('del-malacatos'), _official('del-inamhi')]),
          ),
        ],
      );

      // La del INAMHI no nombra un río: vale para todos.
      expect(find.text('Lluvias y tormentas eléctricas'), findsOneWidget);
      expect(find.textContaining('Malacatos'), findsNothing);
      // La pestaña ya dice "Alertas", y qué hacer va debajo de las pestañas.
      expect(find.text('Alertas'), findsNothing);
      expect(find.text(FloodSafetyBox.title), findsNothing);
    });

    testWidgets(
      'una advertencia oficial de toda la ciudad dice cuántos sectores',
      (tester) async {
        await _pumpBlock(tester, [
          // Ya terminó: así el aviso de arriba no repite el título.
          _official(
            '20261201_inamhi_warning',
            expiresAt: DateTime.now().subtract(const Duration(hours: 1)),
            sectorIds: const ['A2', 'A3', 'A4', 'B1', 'B2'],
          ),
        ]);

        await scrollTo(tester, find.text('Lluvias y tormentas eléctricas'));
        expect(
          find.text('Cubre 5 sectores de Loja con riesgo de inundación.'),
          findsOneWidget,
        );
        expect(find.text('Pronóstico'), findsNothing);
      },
    );

    testWidgets('una alerta vigente dice qué hacer, llama y abre el boletín', (
      tester,
    ) async {
      final links = _Links();
      await _pumpBlock(tester, [
        _official(
          '20261201_inamhi_warning',
          expiresAt: DateTime.now().add(const Duration(days: 1)),
          instruction: 'Evite cruzar ríos y quebradas.',
          url: Uri.parse('https://www.inamhi.gob.ec/boletin.pdf'),
        ),
      ], links: links);

      // El aviso de arriba dice el nivel, qué tan peligroso es y lleva a
      // qué hacer (ADR-0040).
      expect(find.text('Alerta de crecida: peligro alto'), findsOneWidget);
      // Lo que indica el INAMHI suele ser largo: va plegado (E-12).
      expect(find.textContaining('El INAMHI indica'), findsNothing);
      await scrollAndTap(tester, find.text('Ver detalle'));
      expect(
        find.text('El INAMHI indica: Evite cruzar ríos y quebradas.'),
        findsOneWidget,
      );
      await scrollAndTap(tester, find.text('Ver el boletín del INAMHI →'));
      await scrollTo(tester, find.text(FloodSafetyBox.message));
      await scrollAndTap(tester, find.text('Llamar al 911'));
      expect(links.opened.map((uri) => '$uri'), [
        'https://www.inamhi.gob.ec/boletin.pdf',
        'tel:911',
      ]);
    });

    testWidgets('un pronóstico lleva a la portada del INAMHI', (tester) async {
      final links = _Links();
      await _pumpBlock(tester, [
        _alert(
          '20261203_malacatos-centro_watch',
          level: FloodLevel.watch,
          expiresAt: DateTime.now().add(const Duration(hours: 6)),
        ),
      ], links: links);

      expect(
        find.text('Vigilancia de crecida: peligro moderado'),
        findsOneWidget,
      );
      // Y el río, para el lector de pantalla también.
      expect(
        find.bySemanticsLabel(
          RegExp('^Vigilancia de crecida: peligro moderado. Río Malacatos'),
        ),
        findsOneWidget,
      );
      await scrollAndTap(tester, find.text('Ver detalle'));
      expect(find.textContaining('El INAMHI indica'), findsNothing);
      await scrollAndTap(
        tester,
        find.text('Ver las advertencias del INAMHI →'),
      );
      expect(links.opened, [Uri.parse('https://www.inamhi.gob.ec/')]);
    });
  });
}
