import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/core_providers.dart';
import 'package:guardianes_del_rio/core/domain/repositories/external_link_repository.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/core/utils/formatters.dart';
import 'package:guardianes_del_rio/core/widgets/safety_disclaimer.dart';
import 'package:guardianes_del_rio/features/notifications/data/datasources/fcm_topic_datasource.dart';
import 'package:guardianes_del_rio/features/notifications/data/datasources/flood_alert_firestore_datasource.dart';
import 'package:guardianes_del_rio/features/notifications/data/repositories/fcm_alert_subscription_repository.dart';
import 'package:guardianes_del_rio/features/notifications/data/repositories/firestore_flood_alert_repository.dart';
import 'package:guardianes_del_rio/features/notifications/domain/entities/flood_alert.dart';
import 'package:guardianes_del_rio/features/notifications/domain/repositories/flood_alert_repository.dart';
import 'package:guardianes_del_rio/features/notifications/domain/usecases/flood_alert_usecases.dart';
import 'package:guardianes_del_rio/features/notifications/notifications_providers.dart';
import 'package:guardianes_del_rio/features/notifications/presentation/screens/flood_alerts_screen.dart';
import 'package:guardianes_del_rio/features/notifications/presentation/viewmodels/flood_alerts_viewmodel.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/fixtures.dart';
import '../../helpers/pump_app.dart';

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
FloodAlert _official(String id, {DateTime? expiresAt}) => FloodAlert(
  id: id,
  source: FloodAlertSource.official,
  label: 'Lluvias y tormentas eléctricas',
  level: FloodLevel.warning,
  startsAt: DateTime(2026, 12, 1, 19),
  issuer: 'INAMHI',
  createdAt: _now.subtract(const Duration(hours: 1)),
  expiresAt: expiresAt ?? DateTime(2026, 12, 4, 19),
  sectorIds: const ['A3'],
);

class _MockAlerts extends Mock implements FloodAlertRepository {}

class _MockSubscription extends Mock implements AlertSubscriptionRepository {}

class _MockFcm extends Mock implements FcmTopicDataSource {}

/// Suscripción en memoria para las pruebas de pantalla.
final class _FakeSubscription implements AlertSubscriptionRepository {
  _FakeSubscription({this.grant = true});

  final bool grant;
  bool enabled = false;

  @override
  bool get isSupported => true;

  @override
  Future<bool> isEnabled() async => enabled;

  @override
  Future<AlertSubscriptionResult> enable() async {
    if (!grant) return AlertSubscriptionResult.permissionDenied;
    enabled = true;
    return AlertSubscriptionResult.enabled;
  }

  @override
  Future<void> disable() async => enabled = false;
}

final class _Links implements ExternalLinkRepository {
  final List<Uri> opened = [];

  @override
  Future<bool> open(Uri uri) async {
    opened.add(uri);
    return true;
  }
}

final class _FixedAlerts implements FloodAlertRepository {
  _FixedAlerts(this.alerts);

  final List<FloodAlert> alerts;

  @override
  Stream<List<FloodAlert>> watchSince(DateTime since) => Stream.value(alerts);
}

void main() {
  setUpAll(() => registerFallbackValue(DateTime(2000)));

  group('WatchRecentFloodAlertsUseCase', () {
    test(
      'pide los últimos 7 días, ordena y pone los nombres de los sectores',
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
          FakeRiverRepository(),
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

  group('avisos', () {
    test('sin push el ajuste dice que no se puede y no pide nada', () async {
      final settings = await const GetFloodAlertSettingsUseCase(
        NoPushSubscriptionRepository(),
      )();
      expect(settings.supported, isFalse);
      final result = await const SetFloodAlertsEnabledUseCase(
        NoPushSubscriptionRepository(),
      )(enabled: true);
      expect(result, AlertSubscriptionResult.unavailable);
    });

    test('activar y desactivar llaman al repositorio', () async {
      final subscription = _MockSubscription();
      when(() => subscription.isSupported).thenReturn(true);
      when(subscription.enable)
          .thenAnswer((_) async => AlertSubscriptionResult.permissionDenied);
      when(subscription.disable).thenAnswer((_) async {});
      final setEnabled = SetFloodAlertsEnabledUseCase(subscription);

      expect(
        await setEnabled(enabled: true),
        AlertSubscriptionResult.permissionDenied,
      );
      expect(
        await setEnabled(enabled: false),
        AlertSubscriptionResult.disabled,
      );
      verify(subscription.disable).called(1);
    });
  });

  group('FcmAlertSubscriptionRepository', () {
    late SharedPreferences preferences;
    late _MockFcm fcm;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      preferences = await SharedPreferences.getInstance();
      fcm = _MockFcm();
      when(fcm.canReceive).thenAnswer((_) async => true);
      when(fcm.hasPermission).thenAnswer((_) async => true);
      when(fcm.subscribe).thenAnswer((_) async {});
      when(fcm.unsubscribe).thenAnswer((_) async {});
    });

    test('con permiso se suscribe al tema y lo recuerda', () async {
      when(fcm.requestPermission).thenAnswer((_) async => true);
      final repository = FcmAlertSubscriptionRepository(fcm, preferences);

      expect(await repository.enable(), AlertSubscriptionResult.enabled);
      verify(fcm.subscribe).called(1);
      expect(await repository.isEnabled(), isTrue);

      await repository.disable();
      expect(await repository.isEnabled(), isFalse);
    });

    test(
      'activado vuelve a suscribirse y deja de estarlo si quitan el permiso',
      () async {
        SharedPreferences.setMockInitialValues({
          'flood_alerts_enabled_v1': true,
        });
        preferences = await SharedPreferences.getInstance();
        final repository = FcmAlertSubscriptionRepository(fcm, preferences);

        // Tras reinstalar, la preferencia vuelve con la copia de Android: se
        // suscribe otra vez al tema.
        expect(await repository.isEnabled(), isTrue);
        verify(fcm.subscribe).called(1);

        when(fcm.hasPermission).thenAnswer((_) async => false);
        expect(await repository.isEnabled(), isFalse);
      },
    );

    test(
      'sin APNs (iOS) dice que no se puede, no que falta conexión',
      () async {
        when(fcm.canReceive).thenAnswer((_) async => false);
        final repository = FcmAlertSubscriptionRepository(fcm, preferences);

        expect(await repository.enable(), AlertSubscriptionResult.unavailable);
        verifyNever(fcm.requestPermission);
      },
    );

    test('sin permiso no se suscribe', () async {
      when(fcm.requestPermission).thenAnswer((_) async => false);
      final repository = FcmAlertSubscriptionRepository(fcm, preferences);

      expect(
        await repository.enable(),
        AlertSubscriptionResult.permissionDenied,
      );
      verifyNever(fcm.subscribe);
      expect(await repository.isEnabled(), isFalse);
    });

    test('un error de FCM llega como NetworkFailure', () async {
      when(fcm.requestPermission).thenAnswer((_) async => true);
      when(fcm.subscribe).thenThrow(Exception('sin red'));
      final repository = FcmAlertSubscriptionRepository(fcm, preferences);

      await expectLater(repository.enable(), throwsA(isA<NetworkFailure>()));
      expect(await repository.isEnabled(), isFalse);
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

  group('FloodAlertsViewModel', () {
    ProviderContainer container(AlertSubscriptionRepository subscription) {
      final c = ProviderContainer(
        overrides: [
          getFloodAlertSettingsUseCaseProvider.overrideWithValue(
            GetFloodAlertSettingsUseCase(subscription),
          ),
          setFloodAlertsEnabledUseCaseProvider.overrideWithValue(
            SetFloodAlertsEnabledUseCase(subscription),
          ),
        ],
      );
      addTearDown(c.dispose);
      return c;
    }

    test('activar con permiso deja los avisos activados', () async {
      final c = container(_FakeSubscription());
      await c.read(floodAlertsViewModelProvider.future);
      final sub = c.listen(floodAlertsViewModelProvider, (_, _) {});

      await c.read(floodAlertsViewModelProvider.notifier).setEnabled(true);

      final state = sub.read().value!;
      expect(state.settings.enabled, isTrue);
      expect(state.notice, isNull);
    });

    test('sin permiso avisa y quedan desactivados', () async {
      final c = container(_FakeSubscription(grant: false));
      await c.read(floodAlertsViewModelProvider.future);
      final sub = c.listen(floodAlertsViewModelProvider, (_, _) {});

      await c.read(floodAlertsViewModelProvider.notifier).setEnabled(true);

      final state = sub.read().value!;
      expect(state.settings.enabled, isFalse);
      expect(state.notice, FloodAlertsNotice.permissionDenied);
    });

    test('un error deja el ajuste como estaba y lo dice', () async {
      final subscription = _MockSubscription();
      when(() => subscription.isSupported).thenReturn(true);
      when(subscription.isEnabled).thenAnswer((_) async => false);
      when(subscription.enable).thenThrow(const NetworkFailure());
      final c = container(subscription);
      await c.read(floodAlertsViewModelProvider.future);
      final sub = c.listen(floodAlertsViewModelProvider, (_, _) {});

      await c.read(floodAlertsViewModelProvider.notifier).setEnabled(true);

      final state = sub.read().value!;
      expect(state.settings.enabled, isFalse);
      expect(state.busy, isFalse);
      expect(state.notice, FloodAlertsNotice.failed);
    });
  });

  group('pantalla', () {
    testWidgets('muestra primero la seguridad, la alerta y activa los avisos', (
      tester,
    ) async {
      final subscription = _FakeSubscription();
      final officialUntil = DateTime.now().add(const Duration(days: 1));
      await pumpScreen(
        tester,
        const FloodAlertsScreen(),
        overrides: [
          riverRepositoryProvider.overrideWithValue(FakeRiverRepository()),
          floodAlertRepositoryProvider.overrideWithValue(
            _FixedAlerts([
              _alert(
                '20261203_malacatos-centro_warning',
                expiresAt: DateTime.now().add(const Duration(hours: 6)),
              ),
              _official('20261201_inamhi_warning', expiresAt: officialUntil),
            ]),
          ),
          alertSubscriptionRepositoryProvider.overrideWithValue(subscription),
        ],
      );

      expect(find.text('Alertas de crecida'), findsOneWidget);
      expect(find.text('Si el río crece'), findsOneWidget);
      await scrollTo(tester, find.text('Activar avisos'));
      await scrollAndTap(tester, find.text('Activar avisos'));
      expect(find.text('Avisos activados'), findsOneWidget);
      expect(subscription.enabled, isTrue);

      // Desactivar pide confirmación; "Mantener activados" no cambia nada.
      await scrollAndTap(tester, find.text('Desactivar avisos'));
      expect(find.text('¿Desactivar los avisos?'), findsOneWidget);
      await tester.tap(find.text('Mantener activados'));
      await tester.pumpAndSettle();
      expect(subscription.enabled, isTrue);
      await scrollAndTap(tester, find.text('Desactivar avisos'));
      await tester.tap(find.text('Desactivar avisos').last);
      await tester.pumpAndSettle();
      expect(subscription.enabled, isFalse);
      expect(find.text('Activar avisos'), findsOneWidget);

      await scrollTo(tester, find.text('Río Malacatos (centro)'));
      expect(find.text('Alerta'), findsNWidgets(2));
      expect(find.text('Vigente'), findsNWidgets(2));
      expect(find.text('Pronóstico'), findsOneWidget);
      expect(
        find.textContaining('Pico pronosticado: 31,3 m³/s el 4 de diciembre'),
        findsOneWidget,
      );
      expect(find.text('Sectores cercanos: La Tebaida, X9.'), findsOneWidget);

      // La advertencia del INAMHI dice que es oficial, su plazo y qué cubre.
      await scrollTo(tester, find.text('Lluvias y tormentas eléctricas'));
      expect(find.text('Oficial · INAMHI'), findsOneWidget);
      expect(
        find.text(
          'Advertencia desde el 1 de diciembre de 2026 a las 19:00 hasta el '
          '${formatLongDate(officialUntil)} a '
          'las ${_hhmm(officialUntil)}.',
        ),
        findsOneWidget,
      );
      expect(find.text('Cubre: La Tebaida.'), findsOneWidget);

      await scrollTo(tester, find.text('De dónde salen las alertas'));
      expect(find.textContaining('INAMHI'), findsWidgets);
      expect(find.textContaining('CC BY 4.0'), findsOneWidget);
    });

    testWidgets('sin permiso lo explica y sin alertas lo dice', (tester) async {
      await pumpScreen(
        tester,
        const FloodAlertsScreen(),
        overrides: [
          riverRepositoryProvider.overrideWithValue(FakeRiverRepository()),
          floodAlertRepositoryProvider.overrideWithValue(_FixedAlerts([])),
          alertSubscriptionRepositoryProvider.overrideWithValue(
            _FakeSubscription(grant: false),
          ),
        ],
      );

      await scrollTo(tester, find.text('Activar avisos'));
      await scrollAndTap(tester, find.text('Activar avisos'));
      expect(
        find.textContaining('No diste permiso para las notificaciones'),
        findsOneWidget,
      );
      await scrollTo(tester, find.text('Sin alertas en los últimos 7 días'));
    });

    testWidgets('sin push se pueden mirar las alertas igual', (tester) async {
      await pumpScreen(
        tester,
        const FloodAlertsScreen(),
        overrides: [
          riverRepositoryProvider.overrideWithValue(FakeRiverRepository()),
          floodAlertRepositoryProvider.overrideWithValue(
            const EmptyFloodAlertRepository(),
          ),
          alertSubscriptionRepositoryProvider.overrideWithValue(
            const NoPushSubscriptionRepository(),
          ),
        ],
      );

      await scrollTo(
        tester,
        find.textContaining('Los avisos llegan a la app instalada'),
      );
      expect(
        find.textContaining('Los avisos llegan a la app instalada'),
        findsOneWidget,
      );
      expect(find.text('Activar avisos'), findsNothing);
    });

    testWidgets(
      'una advertencia oficial de toda la ciudad dice cuántos sectores',
      (tester) async {
        final official = _official('20261201_inamhi_warning');
        await pumpScreen(
          tester,
          const FloodAlertsScreen(),
          overrides: [
            riverRepositoryProvider.overrideWithValue(FakeRiverRepository()),
            floodAlertRepositoryProvider.overrideWithValue(
              _FixedAlerts([
                FloodAlert(
                  id: official.id,
                  source: official.source,
                  label: official.label,
                  level: official.level,
                  startsAt: official.startsAt,
                  issuer: official.issuer,
                  createdAt: official.createdAt,
                  expiresAt: official.expiresAt,
                  sectorIds: const ['A2', 'A3', 'A4', 'B1', 'B2'],
                ),
              ]),
            ),
            alertSubscriptionRepositoryProvider.overrideWithValue(
              const NoPushSubscriptionRepository(),
            ),
          ],
        );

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
      final official = _official(
        '20261201_inamhi_warning',
        expiresAt: DateTime.now().add(const Duration(days: 1)),
      );
      await pumpScreen(
        tester,
        const FloodAlertsScreen(),
        overrides: [
          riverRepositoryProvider.overrideWithValue(FakeRiverRepository()),
          externalLinkRepositoryProvider.overrideWithValue(links),
          floodAlertRepositoryProvider.overrideWithValue(
            _FixedAlerts([
              FloodAlert(
                id: official.id,
                source: official.source,
                label: official.label,
                level: official.level,
                startsAt: official.startsAt,
                issuer: official.issuer,
                instruction: 'Evite cruzar ríos y quebradas.',
                url: Uri.parse('https://www.inamhi.gob.ec/boletin.pdf'),
                createdAt: official.createdAt,
                expiresAt: official.expiresAt,
                sectorIds: official.sectorIds,
              ),
            ]),
          ),
          alertSubscriptionRepositoryProvider.overrideWithValue(
            const NoPushSubscriptionRepository(),
          ),
        ],
      );

      // El aviso honesto, fijo arriba.
      expect(find.text(SafetyDisclaimer.message), findsOneWidget);

      await scrollTo(tester, find.text('Qué hacer'));
      expect(
        find.text('El INAMHI indica: Evite cruzar ríos y quebradas.'),
        findsOneWidget,
      );
      await scrollAndTap(tester, find.text('Ver el boletín del INAMHI →'));
      await scrollAndTap(tester, find.text('Llamar al 911').last);
      expect(links.opened.map((uri) => '$uri'), [
        'https://www.inamhi.gob.ec/boletin.pdf',
        'tel:911',
      ]);
    });

    testWidgets('un pronóstico lleva a la portada del INAMHI', (tester) async {
      final links = _Links();
      await pumpScreen(
        tester,
        const FloodAlertsScreen(),
        overrides: [
          riverRepositoryProvider.overrideWithValue(FakeRiverRepository()),
          externalLinkRepositoryProvider.overrideWithValue(links),
          floodAlertRepositoryProvider.overrideWithValue(
            _FixedAlerts([
              _alert(
                '20261203_malacatos-centro_warning',
                expiresAt: DateTime.now().add(const Duration(hours: 6)),
              ),
            ]),
          ),
          alertSubscriptionRepositoryProvider.overrideWithValue(
            const NoPushSubscriptionRepository(),
          ),
        ],
      );

      await scrollTo(tester, find.text('Qué hacer'));
      expect(find.textContaining('El INAMHI indica'), findsNothing);
      await scrollAndTap(
        tester,
        find.text('Ver las advertencias del INAMHI →'),
      );
      expect(links.opened, [Uri.parse('https://www.inamhi.gob.ec/')]);
    });

    testWidgets('Perfil lleva a las alertas, también a un invitado', (
      tester,
    ) async {
      final container = await pumpGuardianesApp(tester, location: '/perfil');

      final link = find.textContaining('Alertas de crecida');
      await scrollTo(tester, link);
      await tester.tap(link);
      await tester.pumpAndSettle();

      expect(container.location, '/perfil/alertas');
      expect(find.text('Si el río crece'), findsOneWidget);
    });
  });
}
