import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/core_providers.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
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
            ]),
          ),
          alertSubscriptionRepositoryProvider.overrideWithValue(subscription),
        ],
      );

      expect(find.text('Alertas de crecida'), findsOneWidget);
      expect(find.text('Si el río crece'), findsOneWidget);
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
      expect(find.text('Alerta'), findsOneWidget);
      expect(find.text('Vigente'), findsOneWidget);
      expect(
        find.textContaining('Pico pronosticado: 31,3 m³/s el 4 de diciembre'),
        findsOneWidget,
      );
      expect(find.text('Sectores cercanos: La Tebaida, X9.'), findsOneWidget);

      await scrollTo(
        tester,
        find.text('Es un pronóstico, no una alerta oficial'),
      );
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

      expect(
        find.textContaining('Los avisos llegan a la app instalada'),
        findsOneWidget,
      );
      expect(find.text('Activar avisos'), findsNothing);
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
