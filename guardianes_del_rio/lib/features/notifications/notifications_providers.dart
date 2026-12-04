import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_providers.dart';
import '../../core/data/firebase/firebase_providers.dart';
import 'data/datasources/fcm_topic_datasource.dart';
import 'data/datasources/flood_alert_firestore_datasource.dart';
import 'data/repositories/fcm_alert_subscription_repository.dart';
import 'data/repositories/firestore_flood_alert_repository.dart';
import 'domain/repositories/flood_alert_repository.dart';
import 'domain/usecases/flood_alert_usecases.dart';

// Composición de dependencias de notifications (ADR-0012). Las alertas de
// crecida (ADR-0031) se leen de Firestore y llegan por push con FCM; sin
// Firebase (web de desarrollo, pruebas) no hay alertas ni push.

final floodAlertRepositoryProvider = Provider<FloodAlertRepository>((ref) {
  if (!ref.watch(firebaseAvailableProvider)) {
    return const EmptyFloodAlertRepository();
  }
  return FirestoreFloodAlertRepository(
    FloodAlertFirestoreDataSource(ref.watch(firestoreProvider)),
  );
});

final alertSubscriptionRepositoryProvider =
    Provider<AlertSubscriptionRepository>((ref) {
      // La web es solo para desarrollo (CLAUDE.md): ahí no hay push.
      if (kIsWeb || !ref.watch(firebaseAvailableProvider)) {
        return const NoPushSubscriptionRepository();
      }
      return FcmAlertSubscriptionRepository(
        FcmTopicDataSource(),
        ref.watch(sharedPreferencesProvider),
      );
    });

final watchRecentFloodAlertsUseCaseProvider =
    Provider<WatchRecentFloodAlertsUseCase>(
      (ref) => WatchRecentFloodAlertsUseCase(
        ref.watch(floodAlertRepositoryProvider),
        ref.watch(riverRepositoryProvider),
      ),
    );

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
