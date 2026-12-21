import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'config/app_config.dart';
import 'data/account/account_repository_impl.dart';
import 'data/account/no_account_repository.dart';
import 'data/alerts/flood_alert_firestore_datasource.dart';
import 'data/alerts/firestore_flood_alert_repository.dart';
import 'data/alerts/forecast_flood_alert_repository.dart';
import 'data/api/account_api.dart';
import 'data/api/api_client.dart';
import 'data/api/progress_api.dart';
import 'data/content/content_assets.dart';
import 'data/content/content_source.dart';
import 'data/content/river_repository_impl.dart';
import 'data/firebase/firebase_providers.dart';
import 'data/firebase/firebase_session_repository.dart';
import 'data/firebase/firestore_account_source.dart';
import 'data/firebase/firestore_content_source.dart';
import 'data/firebase/firestore_progress_source.dart';
import 'data/firebase/google_sign_in_source.dart';
import 'data/flows/firestore_river_flow_repository.dart';
import 'data/flows/geoglows_datasource.dart';
import 'data/flows/geoglows_river_flow_repository.dart';
import 'data/flows/river_flow_firestore_datasource.dart';
import 'data/links/url_launcher_link_repository.dart';
import 'data/local/event_queue.dart';
import 'data/local/pending_alias_source.dart';
import 'data/map/mapbox_river_map.dart';
import 'data/progress/api_progress_event_repository.dart';
import 'data/progress/progress_rules.dart';
import 'data/progress/simulated_progress_repository.dart';
import 'data/session/local_session_repository.dart';
import 'domain/entities/account.dart';
import 'domain/entities/app_user.dart';
import 'domain/entities/flood_alert.dart';
import 'domain/entities/player_progress.dart';
import 'domain/repositories/account_repository.dart';
import 'domain/repositories/external_link_repository.dart';
import 'domain/repositories/flood_alert_repository.dart';
import 'domain/repositories/progress_event_repository.dart';
import 'domain/repositories/river_flow_repository.dart';
import 'domain/repositories/river_repository.dart';
import 'domain/repositories/session_repository.dart';
import 'domain/usecases/account_usecases.dart';
import 'domain/usecases/external_link_usecases.dart';
import 'domain/usecases/flood_alert_usecases.dart';
import 'domain/usecases/informative_progress_usecases.dart';
import 'domain/usecases/session_usecases.dart';
import 'widgets/map/river_map.dart';
import 'widgets/map/schematic_river_map.dart';

// Raíz de composición de lo compartido (ADR-0012): aquí se decide qué
// implementación usa la app. Las features dependen de los contratos.

/// Se inyecta en `main.dart`, ya inicializado, para leerlo sin esperas.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw StateError('Falta inyectar SharedPreferences en main.dart'),
);

final contentAssetsProvider = Provider<ContentAssets>(
  (ref) => ContentAssets(rootBundle),
);

/// Sectores y juegos desde Firestore cuando hay Firebase, con lo empaquetado
/// como respaldo; si no, solo lo empaquetado (ADR-0021).
final contentSourceProvider = Provider<ContentSource>((ref) {
  final bundled = ref.watch(contentAssetsProvider);
  if (!ref.watch(firebaseAvailableProvider)) return bundled;
  return FirestoreContentSource(ref.watch(firestoreProvider), bundled);
});

final riverRepositoryProvider = Provider<RiverRepository>(
  (ref) => RiverRepositoryImpl(ref.watch(contentSourceProvider)),
);

/// Google Sign-In en el teléfono si `.env` trae `GOOGLE_SERVER_CLIENT_ID`. En
/// la web de desarrollo Firebase abre su propia ventana y no hace falta.
final googleSignInSourceProvider = Provider<GoogleSignInSource?>((ref) {
  final clientId = AppConfig.googleServerClientId;
  return kIsWeb || clientId.isEmpty ? null : GoogleSignInSource(clientId);
});

/// Firebase Auth si Firebase está configurado; si no (web de desarrollo y
/// pruebas), el invitado local (ADR-0020).
final sessionRepositoryProvider = Provider<SessionRepository>((ref) {
  final preferences = ref.watch(sharedPreferencesProvider);
  if (ref.watch(firebaseAvailableProvider)) {
    final repository = FirebaseSessionRepository(
      ref.watch(firebaseAuthProvider),
      preferences,
      google: ref.watch(googleSignInSourceProvider),
    );
    ref.onDispose(repository.dispose);
    return repository;
  }
  final repository = LocalSessionRepository(preferences);
  ref.onDispose(repository.dispose);
  return repository;
});

/// Estado de la sesión: lo que depende del usuario se reconstruye al entrar
/// o salir.
final sessionStatusProvider = StreamProvider<SessionStatus>(
  (ref) => ref.watch(sessionRepositoryProvider).watchSession(),
);

/// Cada cambio del usuario de la sesión, también al vincular un invitado o
/// verificar el correo (ADR-0026).
final sessionUserProvider = StreamProvider<AppUser>(
  (ref) => ref.watch(sessionRepositoryProvider).watchUser(),
);

/// El usuario de la sesión con el alias de su perfil (`users/{uid}`), si ya
/// llegó.
final currentUserProvider = Provider<AppUser>((ref) {
  ref.watch(sessionStatusProvider);
  ref.watch(sessionUserProvider);
  final user = ref.watch(sessionRepositoryProvider).currentUser;
  final alias = ref.watch(myAccountProvider).value?.alias;
  return alias == null || alias.isEmpty ? user : user.copyWith(alias: alias);
});

/// La propia cuenta: `users/{uid}` y `/me` en el modo servidor; nada en el
/// modo local, que no tiene cuentas (ADR-0026).
final accountRepositoryProvider = Provider<AccountRepository>((ref) {
  if (!ref.watch(serverProgressProvider)) return const NoAccountRepository();
  final session = ref.watch(sessionRepositoryProvider);
  return AccountRepositoryImpl(
    AccountApi(ref.watch(apiClientProvider)),
    FirestoreAccountSource(ref.watch(firestoreProvider)),
    PendingAliasSource(ref.watch(sharedPreferencesProvider)),
    signedInUid: () => session.status == SessionStatus.signedIn
        ? session.currentUser.uid
        : null,
  );
});

final watchAccountUseCaseProvider = Provider<WatchAccountUseCase>(
  (ref) => WatchAccountUseCase(
    ref.watch(accountRepositoryProvider),
    ref.watch(sessionRepositoryProvider),
  ),
);

/// Perfil de la cuenta abierta; `null` para un invitado o mientras se crea.
final myAccountProvider = StreamProvider<Account?>((ref) {
  // Se vuelve a escuchar al entrar, salir o vincular un invitado.
  ref.watch(sessionStatusProvider);
  ref.watch(
    sessionUserProvider.select(
      (user) => (user.value?.uid, user.value?.isGuest),
    ),
  );
  return ref.watch(watchAccountUseCaseProvider)();
});

final updateAliasUseCaseProvider = Provider<UpdateAliasUseCase>(
  (ref) => UpdateAliasUseCase(ref.watch(accountRepositoryProvider)),
);

final deleteAccountUseCaseProvider = Provider<DeleteAccountUseCase>(
  (ref) => DeleteAccountUseCase(
    ref.watch(accountRepositoryProvider),
    ref.watch(sessionRepositoryProvider),
  ),
);

final checkAccountAccessUseCaseProvider = Provider<CheckAccountAccessUseCase>(
  (ref) => CheckAccountAccessUseCase(ref.watch(sessionRepositoryProvider)),
);

/// Qué le falta a la sesión para reportar (`true`: con el correo verificado)
/// o para jugar, ver misiones e insignias (`false`). Cambia al entrar, al
/// vincular un invitado y al verificar el correo.
final accountAccessProvider = Provider.family<AccountAccess, bool>((
  ref,
  needsVerifiedEmail,
) {
  ref.watch(currentUserProvider);
  return ref.watch(checkAccountAccessUseCaseProvider)(
    needsVerifiedEmail: needsVerifiedEmail,
  );
});

final signInAsGuestUseCaseProvider = Provider<SignInAsGuestUseCase>(
  (ref) => SignInAsGuestUseCase(ref.watch(sessionRepositoryProvider)),
);

final signInWithEmailUseCaseProvider = Provider<SignInWithEmailUseCase>(
  (ref) => SignInWithEmailUseCase(ref.watch(sessionRepositoryProvider)),
);

final registerWithEmailUseCaseProvider = Provider<RegisterWithEmailUseCase>(
  (ref) => RegisterWithEmailUseCase(
    ref.watch(sessionRepositoryProvider),
    ref.watch(accountRepositoryProvider),
  ),
);

final signInWithGoogleUseCaseProvider = Provider<SignInWithGoogleUseCase>(
  (ref) => SignInWithGoogleUseCase(
    ref.watch(sessionRepositoryProvider),
    ref.watch(accountRepositoryProvider),
  ),
);

final sendPasswordResetUseCaseProvider = Provider<SendPasswordResetUseCase>(
  (ref) => SendPasswordResetUseCase(ref.watch(sessionRepositoryProvider)),
);

final verifyEmailUseCaseProvider = Provider<VerifyEmailUseCase>(
  (ref) => VerifyEmailUseCase(ref.watch(sessionRepositoryProvider)),
);

final signOutUseCaseProvider = Provider<SignOutUseCase>(
  (ref) => SignOutUseCase(
    ref.watch(sessionRepositoryProvider),
    ref.watch(progressEventRepositoryProvider),
  ),
);

final progressRulesProvider = FutureProvider<ProgressRules>((ref) async {
  final json = await ref.watch(contentAssetsProvider).load('gamification');
  return ProgressRules.fromJson(json! as Map<String, dynamic>);
});

/// URL de la API (`--dart-define=API_BASE_URL`); vacía es el modo local.
final apiBaseUrlProvider = Provider<String>((ref) => AppConfig.apiBaseUrl);

/// Modo servidor: hay API y Firebase. El backend calcula el progreso y lo
/// guarda con la sesión; si no, lo calcula el teléfono y se queda en él
/// (ADR-0020). Las pantallas lo usan también para decir dónde se guarda.
final serverProgressProvider = Provider<bool>(
  (ref) =>
      ref.watch(apiBaseUrlProvider).isNotEmpty &&
      ref.watch(firebaseAvailableProvider),
);

/// Cliente de la API con el ID token de la sesión. Solo existe en el modo
/// servidor ([serverProgressProvider]); en el modo local nadie lo lee.
final apiClientProvider = Provider<ApiClient>((ref) {
  final auth = ref.watch(firebaseAuthProvider);
  final client = ApiClient(
    baseUrl: ref.watch(apiBaseUrlProvider),
    idToken: ({required refresh}) => firebaseIdToken(auth, refresh: refresh),
  );
  ref.onDispose(client.close);
  return client;
});

/// Despierta la API al abrir la app, sin hacer esperar a nadie (ADR-0043). Lo
/// escucha `GuardianesApp`: mientras la persona lee la Bienvenida o escribe su
/// correo, la API arranca. En el modo local no hace nada.
final apiWakeUpProvider = FutureProvider<void>((ref) async {
  if (ref.watch(serverProgressProvider)) {
    await ref.watch(apiClientProvider).wakeUp();
  }
});

final progressEventRepositoryProvider = Provider<ProgressEventRepository>((
  ref,
) {
  final preferences = ref.watch(sharedPreferencesProvider);
  if (ref.watch(serverProgressProvider)) {
    final session = ref.watch(sessionRepositoryProvider);
    final repository = ApiProgressEventRepository(
      api: ProgressApi(ref.watch(apiClientProvider)),
      progress: FirestoreProgressSource(ref.watch(firestoreProvider)),
      queue: EventQueue(preferences),
      loadRules: () => ref.read(progressRulesProvider.future),
      signedInUid: () => session.status == SessionStatus.signedIn
          ? session.currentUser.uid
          : null,
      isGuest: () => session.currentUser.isGuest,
    );
    ref.onDispose(repository.dispose);
    return repository;
  }
  final repository = SimulatedProgressRepository(
    loadRules: () => ref.read(progressRulesProvider.future),
    store: PreferencesProgressStore(preferences),
  );
  ref.onDispose(repository.dispose);
  return repository;
});

/// Gotas XP por actividad informativa (ADR-0027). Los emiten Inicio, las fichas
/// y Eco-Datos; viven aquí porque son de varias features (regla 4).
final recordDailyVisitUseCaseProvider = Provider<RecordDailyVisitUseCase>(
  (ref) => RecordDailyVisitUseCase(
    ref.watch(progressEventRepositoryProvider),
    ref.watch(sessionRepositoryProvider),
  ),
);

final recordContentViewUseCaseProvider = Provider<RecordContentViewUseCase>(
  (ref) => RecordContentViewUseCase(
    ref.watch(progressEventRepositoryProvider),
    ref.watch(sessionRepositoryProvider),
  ),
);

/// Progreso del jugador, para la cabecera y cualquier pantalla. Se vuelve a
/// escuchar también al vincular un invitado: su uid no cambia, pero desde
/// entonces tiene un resumen que pedir.
final playerProgressProvider = StreamProvider<PlayerProgress>((ref) {
  final (uid, _) = ref.watch(
    currentUserProvider.select((user) => (user.uid, user.isGuest)),
  );
  return ref.watch(progressEventRepositoryProvider).watchProgress(uid);
});

/// Mapa disponible: Mapbox si hay token; si no, el esquemático.
final riverMapBuilderProvider = Provider<RiverMapBuilder>((ref) {
  final token = AppConfig.mapboxToken;
  if (token.isEmpty) {
    debugPrint('Sin MAPBOX_TOKEN: se usa el mapa esquemático.');
    return (props) => SchematicRiverMap(props: props);
  }
  if (!AppConfig.looksLikeMapboxToken(token)) {
    debugPrint(
      'MAPBOX_TOKEN no tiene la forma pk.<carga>.<firma>: revisa .env.',
    );
  }
  MapboxOptions.setAccessToken(token);
  return (props) => MapboxRiverMap(props: props);
});

/// Abrir el marcador (911) o una página oficial (ADR-0032). En tests se
/// sobreescribe el repositorio.
final externalLinkRepositoryProvider = Provider<ExternalLinkRepository>(
  (ref) => const UrlLauncherLinkRepository(),
);

final openExternalLinkUseCaseProvider = Provider<OpenExternalLinkUseCase>(
  (ref) => OpenExternalLinkUseCase(ref.watch(externalLinkRepositoryProvider)),
);

/// El caudal estimado de los tramos vigilados (ADR-0039). En el modo servidor
/// lo guarda el backend en Firestore; en el modo local, sin backend, la app se
/// lo pide a GEOGLOWS. Vive en `core/` porque lo usan Eco-Datos y, en el modo
/// local, las alertas (ADR-0040). En tests se sobreescribe.
final riverFlowRepositoryProvider = Provider<RiverFlowRepository>((ref) {
  if (ref.watch(serverProgressProvider)) {
    return FirestoreRiverFlowRepository(
      RiverFlowFirestoreDataSource(ref.watch(firestoreProvider)),
    );
  }
  final geoglows = GeoglowsDataSource();
  ref.onDispose(geoglows.close);
  return GeoglowsRiverFlowRepository(
    geoglows,
    ref.watch(contentAssetsProvider),
  );
});

/// Alertas de crecida (ADR-0031 y ADR-0032). En el modo servidor, las de
/// `alerts/` que crea el backend. En el modo local no hay backend que las cree:
/// salen del mismo pronóstico que pide la app (ADR-0040). Viven en `core/`
/// porque las muestran Eco-Datos, Inicio y el mapa (regla 4).
final floodAlertRepositoryProvider = Provider<FloodAlertRepository>((ref) {
  if (ref.watch(serverProgressProvider)) {
    return FirestoreFloodAlertRepository(
      FloodAlertFirestoreDataSource(ref.watch(firestoreProvider)),
    );
  }
  return ForecastFloodAlertRepository(ref.watch(riverFlowRepositoryProvider));
});

final watchRecentFloodAlertsUseCaseProvider =
    Provider<WatchRecentFloodAlertsUseCase>(
      (ref) => WatchRecentFloodAlertsUseCase(
        ref.watch(floodAlertRepositoryProvider),
        ref.watch(riverRepositoryProvider),
      ),
    );

/// Alertas de crecida de los últimos 7 días, en vivo, para cualquier pantalla.
final recentFloodAlertsProvider = StreamProvider.autoDispose<List<FloodAlert>>(
  (ref) => ref.watch(watchRecentFloodAlertsUseCaseProvider)(),
);

/// Los sectores con una alerta vigente, en vivo. Mientras cargan o si fallan,
/// ninguno: el mapa no espera por ellos.
final activeFloodSectorIdsProvider = Provider.autoDispose<Set<String>>(
  (ref) =>
      activeFloodSectorIds(ref.watch(recentFloodAlertsProvider).value ?? []),
);
