import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/entities/zone.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/core/widgets/safety_disclaimer.dart';
import 'package:guardianes_del_rio/features/notifications/data/datasources/fcm_topic_datasource.dart';
import 'package:guardianes_del_rio/features/notifications/data/datasources/push_preferences_source.dart';
import 'package:guardianes_del_rio/features/notifications/data/repositories/fcm_alert_subscription_repository.dart';
import 'package:guardianes_del_rio/features/notifications/domain/entities/flood_alert_settings.dart';
import 'package:guardianes_del_rio/features/notifications/domain/entities/incoming_push.dart';
import 'package:guardianes_del_rio/features/notifications/domain/repositories/alert_subscription_repository.dart';
import 'package:guardianes_del_rio/features/notifications/domain/repositories/incoming_push_repository.dart';
import 'package:guardianes_del_rio/features/notifications/domain/usecases/alert_subscription_usecases.dart';
import 'package:guardianes_del_rio/features/notifications/domain/usecases/incoming_push_usecases.dart';
import 'package:guardianes_del_rio/features/notifications/notifications_providers.dart';
import 'package:guardianes_del_rio/features/notifications/presentation/screens/flood_notices_screen.dart';
import 'package:guardianes_del_rio/features/notifications/presentation/viewmodels/flood_alerts_viewmodel.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/pump_app.dart';

class _MockSubscription extends Mock implements AlertSubscriptionRepository {}

class _MockFcm extends Mock implements FcmTopicDataSource {}

/// Suscripción en memoria para las pruebas de pantalla.
final class _FakeSubscription implements AlertSubscriptionRepository {
  _FakeSubscription({this.grant = true});

  final bool grant;
  bool enabled = false;
  Zone? chosen;

  @override
  bool get isSupported => true;

  @override
  Future<bool> isEnabled() async => enabled;

  @override
  Future<Zone?> zone() async => chosen;

  @override
  Future<AlertSubscriptionResult> enable() async {
    if (!grant) return AlertSubscriptionResult.permissionDenied;
    enabled = true;
    return AlertSubscriptionResult.enabled;
  }

  @override
  Future<void> setZone(Zone? zone) async => chosen = zone;

  @override
  Future<void> disable() async => enabled = false;
}

/// Avisos push a mano: la prueba decide cuándo llega uno.
final class _ManualPush implements IncomingPushRepository {
  final foregroundController = StreamController<IncomingPush>.broadcast();
  final openedController = StreamController<IncomingPush>.broadcast();

  @override
  Stream<IncomingPush> foreground() => foregroundController.stream;

  @override
  Stream<IncomingPush> opened() => openedController.stream;
}

void main() {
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

    test('el ajuste trae la zona elegida', () async {
      final subscription = _FakeSubscription()
        ..enabled = true
        ..chosen = Zone.north;

      final settings = await GetFloodAlertSettingsUseCase(subscription)();

      expect(settings.enabled, isTrue);
      expect(settings.zone, Zone.north);
    });

    test('elegir zona sin push no hace nada', () async {
      final subscription = _MockSubscription();
      when(() => subscription.isSupported).thenReturn(false);

      await SetFloodAlertZoneUseCase(subscription)(Zone.south);

      verifyNever(() => subscription.setZone(any()));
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
      when(() => fcm.subscribe(any())).thenAnswer((_) async {});
      when(() => fcm.unsubscribe(any())).thenAnswer((_) async {});
    });

    test('los temas son el de toda Loja y uno por zona', () {
      expect(floodAlertsTopicFor(null), 'flood-alerts');
      expect(floodAlertsTopicFor('norte'), 'flood-alerts-norte');
    });

    test(
      'con permiso se suscribe al tema de toda Loja y lo recuerda',
      () async {
        when(fcm.requestPermission).thenAnswer((_) async => true);
        final repository = FcmAlertSubscriptionRepository(
          fcm,
          PushPreferencesSource(preferences),
        );

        expect(await repository.enable(), AlertSubscriptionResult.enabled);
        verify(() => fcm.subscribe('flood-alerts')).called(1);
        expect(await repository.isEnabled(), isTrue);

        await repository.disable();
        verify(() => fcm.unsubscribe('flood-alerts')).called(1);
        expect(await repository.isEnabled(), isFalse);
      },
    );

    test(
      'cambiar de zona con los avisos activados cambia de tema y lo recuerda',
      () async {
        when(fcm.requestPermission).thenAnswer((_) async => true);
        final repository = FcmAlertSubscriptionRepository(
          fcm,
          PushPreferencesSource(preferences),
        );
        await repository.enable();

        await repository.setZone(Zone.north);

        verifyInOrder([
          () => fcm.subscribe('flood-alerts-norte'),
          () => fcm.unsubscribe('flood-alerts'),
        ]);
        expect(await repository.zone(), Zone.north);
        expect(preferences.getString('flood_alerts_zone_v1'), 'norte');

        await repository.setZone(null);
        verify(() => fcm.unsubscribe('flood-alerts-norte')).called(1);
        expect(await repository.zone(), isNull);
      },
    );

    test('si solo falla dejar el tema viejo, la zona nueva vale y el viejo '
        'se deja la próxima vez', () async {
      when(fcm.requestPermission).thenAnswer((_) async => true);
      when(fcm.hasPermission).thenAnswer((_) async => true);
      final repository = FcmAlertSubscriptionRepository(
        fcm,
        PushPreferencesSource(preferences),
      );
      await repository.enable();
      when(() => fcm.unsubscribe('flood-alerts'))
          .thenThrow(Exception('sin red'));

      await repository.setZone(Zone.north);
      expect(await repository.zone(), Zone.north);

      when(() => fcm.unsubscribe('flood-alerts')).thenAnswer((_) async {});
      expect(await repository.isEnabled(), isTrue);
      verify(() => fcm.unsubscribe('flood-alerts')).called(2);
      expect(preferences.getString('flood_alerts_leave_v1'), isNull);
    });

    test('con los avisos apagados, la zona solo se guarda', () async {
      final repository = FcmAlertSubscriptionRepository(
        fcm,
        PushPreferencesSource(preferences),
      );

      await repository.setZone(Zone.south);

      verifyNever(() => fcm.subscribe(any()));
      expect(await repository.zone(), Zone.south);

      // Al activarlos, se suscribe al tema de la zona guardada.
      when(fcm.requestPermission).thenAnswer((_) async => true);
      await repository.enable();
      verify(() => fcm.subscribe('flood-alerts-sur')).called(1);
    });

    test(
      'activado vuelve a suscribirse y deja de estarlo si quitan el permiso',
      () async {
        SharedPreferences.setMockInitialValues({
          'flood_alerts_enabled_v1': true,
          'flood_alerts_zone_v1': 'centro',
        });
        preferences = await SharedPreferences.getInstance();
        final repository = FcmAlertSubscriptionRepository(
          fcm,
          PushPreferencesSource(preferences),
        );

        // Tras reinstalar, la preferencia vuelve con la copia de Android: se
        // suscribe otra vez al tema de su zona.
        expect(await repository.isEnabled(), isTrue);
        verify(() => fcm.subscribe('flood-alerts-centro')).called(1);

        when(fcm.hasPermission).thenAnswer((_) async => false);
        expect(await repository.isEnabled(), isFalse);
      },
    );

    test(
      'sin APNs (iOS) dice que no se puede, no que falta conexión',
      () async {
        when(fcm.canReceive).thenAnswer((_) async => false);
        final repository = FcmAlertSubscriptionRepository(
          fcm,
          PushPreferencesSource(preferences),
        );

        expect(await repository.enable(), AlertSubscriptionResult.unavailable);
        verifyNever(fcm.requestPermission);
      },
    );

    test('sin permiso no se suscribe', () async {
      when(fcm.requestPermission).thenAnswer((_) async => false);
      final repository = FcmAlertSubscriptionRepository(
        fcm,
        PushPreferencesSource(preferences),
      );

      expect(
        await repository.enable(),
        AlertSubscriptionResult.permissionDenied,
      );
      verifyNever(() => fcm.subscribe(any()));
      expect(await repository.isEnabled(), isFalse);
    });

    test('un error de FCM llega como NetworkFailure', () async {
      when(fcm.requestPermission).thenAnswer((_) async => true);
      when(() => fcm.subscribe(any())).thenThrow(Exception('sin red'));
      final repository = FcmAlertSubscriptionRepository(
        fcm,
        PushPreferencesSource(preferences),
      );

      await expectLater(repository.enable(), throwsA(isA<NetworkFailure>()));
      expect(await repository.isEnabled(), isFalse);
      // Cambiar de zona tampoco la guarda si FCM falla.
      await preferences.setBool('flood_alerts_enabled_v1', true);
      await expectLater(
        repository.setZone(Zone.north),
        throwsA(isA<NetworkFailure>()),
      );
      expect(await repository.zone(), isNull);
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
          setFloodAlertZoneUseCaseProvider.overrideWithValue(
            SetFloodAlertZoneUseCase(subscription),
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

    test('elegir zona la guarda y la conserva al activar', () async {
      final subscription = _FakeSubscription();
      final c = container(subscription);
      await c.read(floodAlertsViewModelProvider.future);
      final sub = c.listen(floodAlertsViewModelProvider, (_, _) {});
      final viewModel = c.read(floodAlertsViewModelProvider.notifier);

      await viewModel.setZone(Zone.center);
      await viewModel.setEnabled(true);

      expect(subscription.chosen, Zone.center);
      expect(sub.read().value!.settings.zone, Zone.center);
      expect(sub.read().value!.settings.enabled, isTrue);
    });

    test('un error deja el ajuste como estaba y lo dice', () async {
      final subscription = _MockSubscription();
      when(() => subscription.isSupported).thenReturn(true);
      when(subscription.isEnabled).thenAnswer((_) async => false);
      when(subscription.zone).thenAnswer((_) async => null);
      when(subscription.enable).thenThrow(const NetworkFailure());
      when(() => subscription.setZone(any())).thenThrow(const NetworkFailure());
      final c = container(subscription);
      await c.read(floodAlertsViewModelProvider.future);
      final sub = c.listen(floodAlertsViewModelProvider, (_, _) {});
      final viewModel = c.read(floodAlertsViewModelProvider.notifier);

      await viewModel.setEnabled(true);
      expect(sub.read().value!.settings.enabled, isFalse);
      expect(sub.read().value!.busy, isFalse);
      expect(sub.read().value!.notice, FloodAlertsNotice.failed);

      await viewModel.setZone(Zone.north);
      expect(sub.read().value!.settings.zone, isNull);
      expect(sub.read().value!.notice, FloodAlertsNotice.failed);
    });
  });

  group('IncomingPush', () {
    test('el tipo del aviso dice adónde lleva', () {
      expect(PushKind.fromType('flood_alert'), PushKind.floodAlert);
      expect(PushKind.fromType('report_status'), PushKind.reportStatus);
      expect(PushKind.fromType('otro'), PushKind.other);
      expect(PushKind.fromType(null), PushKind.other);
    });

    test('con la app abierta se descartan los avisos vacíos', () async {
      final push = _ManualPush();
      final received = <IncomingPush>[];
      final subscription = WatchForegroundPushUseCase(
        push,
      )().listen(received.add);
      addTearDown(subscription.cancel);

      push.foregroundController
        ..add(const IncomingPush(kind: PushKind.floodAlert, title: '  '))
        ..add(
          const IncomingPush(
            kind: PushKind.floodAlert,
            title: 'Lluvias fuertes en tu zona (Norte)',
          ),
        );
      await Future<void>.delayed(Duration.zero);

      expect(received.single.title, 'Lluvias fuertes en tu zona (Norte)');
    });

    test('un aviso tocado sin destino no navega', () async {
      final push = _ManualPush();
      final received = <IncomingPush>[];
      final subscription = WatchOpenedPushUseCase(push)().listen(received.add);
      addTearDown(subscription.cancel);

      push.openedController
        ..add(const IncomingPush(kind: PushKind.other))
        ..add(const IncomingPush(kind: PushKind.reportStatus));
      await Future<void>.delayed(Duration.zero);

      expect(received.single.kind, PushKind.reportStatus);
    });
  });

  group('pantalla de avisos', () {
    testWidgets('activa, elige la zona y desactiva con confirmación', (
      tester,
    ) async {
      final subscription = _FakeSubscription();
      await pumpScreen(
        tester,
        const FloodNoticesScreen(),
        overrides: [
          alertSubscriptionRepositoryProvider.overrideWithValue(subscription),
        ],
      );

      expect(find.text('Avisos de crecida'), findsOneWidget);
      await scrollAndTap(tester, find.text('Zona Norte'));
      expect(subscription.chosen, Zone.north);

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

      // El aviso honesto va al final: la app no reemplaza al ECU 911.
      await scrollTo(tester, find.text(SafetyDisclaimer.message));
    });

    testWidgets('sin permiso lo explica', (tester) async {
      await pumpScreen(
        tester,
        const FloodNoticesScreen(),
        overrides: [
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
    });

    testWidgets('sin push lleva a mirar las alertas en Eco-Datos', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const FloodNoticesScreen(),
        overrides: [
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
      expect(find.text('Toda Loja'), findsNothing);
    });

    testWidgets(
      'Perfil → Cuenta y privacidad → Avisos de crecida, también a un invitado',
      (tester) async {
        final container = await pumpGuardianesApp(tester, location: '/perfil');

        await scrollAndTap(tester, find.text('Cuenta y privacidad'));
        expect(container.location, '/perfil/cuenta');
        await scrollAndTap(tester, find.text('Avisos de crecida'));
        expect(container.location, '/perfil/cuenta/avisos');
        // Sin Firebase (pruebas) no hay push: lo dice en lugar del botón.
        expect(
          find.textContaining('Los avisos llegan a la app instalada'),
          findsOneWidget,
        );
      },
    );
  });

  group('ForegroundPushListener', () {
    testWidgets('con la app abierta muestra el aviso y lleva a "Qué hacer"', (
      tester,
    ) async {
      final push = _ManualPush();
      final container = await pumpGuardianesApp(
        tester,
        location: '/perfil',
        incomingPush: push,
      );

      push.foregroundController.add(
        const IncomingPush(
          kind: PushKind.floodAlert,
          title: 'Lluvias fuertes en tu zona (Sur)',
          body: 'Son lluvias, no una crecida. Toca para ver qué hacer.',
        ),
      );
      await tester.pumpAndSettle();
      // "Toca…" es para la bandeja; aquí se usa el botón.
      expect(
        find.text(
          'Lluvias fuertes en tu zona (Sur). Son lluvias, no una crecida.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Ver qué hacer'));
      await tester.pumpAndSettle();
      expect(container.location, '/inicio/calidad-agua');
    });

    testWidgets('un aviso tocado en la bandeja abre su pantalla', (
      tester,
    ) async {
      final push = _ManualPush();
      final container = await pumpGuardianesApp(
        tester,
        location: '/perfil',
        incomingPush: push,
      );

      push.openedController.add(const IncomingPush(kind: PushKind.floodAlert));
      await tester.pumpAndSettle();

      expect(container.location, '/inicio/calidad-agua');
    });
  });
}
