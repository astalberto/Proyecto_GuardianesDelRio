import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_providers.dart';
import '../../core/data/api/account_api.dart';
import '../../core/data/firebase/firebase_providers.dart';
import 'data/datasources/fcm_message_datasource.dart';
import 'data/datasources/fcm_topic_datasource.dart';
import 'data/datasources/push_preferences_source.dart';
import 'data/repositories/fcm_alert_subscription_repository.dart';
import 'data/repositories/fcm_incoming_push_repository.dart';
import 'data/repositories/fcm_report_push_repository.dart';
import 'domain/repositories/alert_subscription_repository.dart';
import 'domain/repositories/incoming_push_repository.dart';
import 'domain/repositories/report_push_repository.dart';
import 'domain/usecases/alert_subscription_usecases.dart';
import 'domain/usecases/incoming_push_usecases.dart';
import 'domain/usecases/report_push_usecases.dart';

// Composición de dependencias de notifications (ADR-0012). Las alertas de
// crecida se leen en `core/` (las muestran Eco-Datos, Inicio y el mapa); aquí
// quedan los avisos push: la suscripción por zona (ADR-0037), el aviso de un
// reporte (ADR-0034) y lo que llega con la app abierta. Sin Firebase (web de
// desarrollo, pruebas) no hay push.

/// Si este teléfono puede recibir push: no en la web (solo desarrollo,
/// CLAUDE.md) ni sin Firebase.
final _pushAvailableProvider = Provider<bool>(
  (ref) => !kIsWeb && ref.watch(firebaseAvailableProvider),
);

final _pushPreferencesProvider = Provider<PushPreferencesSource>(
  (ref) => PushPreferencesSource(ref.watch(sharedPreferencesProvider)),
);

final alertSubscriptionRepositoryProvider =
    Provider<AlertSubscriptionRepository>((ref) {
      if (!ref.watch(_pushAvailableProvider)) {
        return const NoPushSubscriptionRepository();
      }
      return FcmAlertSubscriptionRepository(
        FcmTopicDataSource(),
        ref.watch(_pushPreferencesProvider),
      );
    });

final getFloodAlertSettingsUseCaseProvider =
    Provider<GetFloodAlertSettingsUseCase>(
      (ref) => GetFloodAlertSettingsUseCase(
        ref.watch(alertSubscriptionRepositoryProvider),
      ),
    );

final setFloodAlertsEnabledUseCaseProvider =
    Provider<SetFloodAlertsEnabledUseCase>(
      (ref) => SetFloodAlertsEnabledUseCase(
        ref.watch(alertSubscriptionRepositoryProvider),
      ),
    );

final setFloodAlertZoneUseCaseProvider = Provider<SetFloodAlertZoneUseCase>(
  (ref) =>
      SetFloodAlertZoneUseCase(ref.watch(alertSubscriptionRepositoryProvider)),
);

final incomingPushRepositoryProvider = Provider<IncomingPushRepository>((ref) {
  if (!ref.watch(_pushAvailableProvider)) {
    return const NoIncomingPushRepository();
  }
  return FcmIncomingPushRepository(FcmMessageDataSource());
});

final watchForegroundPushUseCaseProvider = Provider<WatchForegroundPushUseCase>(
  (ref) =>
      WatchForegroundPushUseCase(ref.watch(incomingPushRepositoryProvider)),
);

final watchOpenedPushUseCaseProvider = Provider<WatchOpenedPushUseCase>(
  (ref) => WatchOpenedPushUseCase(ref.watch(incomingPushRepositoryProvider)),
);

/// El aviso de cambio de estado de un reporte (ADR-0034): solo en el modo
/// servidor, con Firebase y fuera de la web.
final reportPushRepositoryProvider = Provider<ReportPushRepository>((ref) {
  if (!ref.watch(_pushAvailableProvider) ||
      !ref.watch(serverProgressProvider)) {
    return const NoReportPushRepository();
  }
  return FcmReportPushRepository(
    FcmTopicDataSource(),
    AccountApi(ref.watch(apiClientProvider)),
    ref.watch(_pushPreferencesProvider),
  );
});

final syncReportPushUseCaseProvider = Provider<SyncReportPushUseCase>(
  (ref) => SyncReportPushUseCase(ref.watch(reportPushRepositoryProvider)),
);

/// Sigue la sesión toda la vida de la app (lo escucha `GuardianesApp`): al
/// entrar con una cuenta se suscribe a su tema y al salir lo deja.
final reportPushSyncProvider = Provider<void>((ref) {
  final sync = ref.watch(syncReportPushUseCaseProvider);
  ref.listen(
    sessionUserProvider.select(
      (user) => (uid: user.value?.uid, isGuest: user.value?.isGuest ?? true),
    ),
    (_, session) => sync(uid: session.uid, isGuest: session.isGuest),
    fireImmediately: true,
  );
});
