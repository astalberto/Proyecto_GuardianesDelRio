import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'config/app_config.dart';
import 'data/api/api_client.dart';
import 'data/api/progress_api.dart';
import 'data/content/content_assets.dart';
import 'data/content/content_source.dart';
import 'data/content/river_repository_impl.dart';
import 'data/firebase/firebase_providers.dart';
import 'data/firebase/firebase_session_repository.dart';
import 'data/firebase/firestore_content_source.dart';
import 'data/firebase/firestore_progress_source.dart';
import 'data/local/event_queue.dart';
import 'data/map/mapbox_river_map.dart';
import 'data/progress/api_progress_event_repository.dart';
import 'data/progress/progress_rules.dart';
import 'data/progress/simulated_progress_repository.dart';
import 'data/session/local_session_repository.dart';
import 'domain/entities/app_user.dart';
import 'domain/entities/player_progress.dart';
import 'domain/repositories/progress_event_repository.dart';
import 'domain/repositories/river_repository.dart';
import 'domain/repositories/session_repository.dart';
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

/// Firebase Auth si Firebase está configurado; si no (web de desarrollo y
/// pruebas), el invitado local (ADR-0020).
final sessionRepositoryProvider = Provider<SessionRepository>((ref) {
  final preferences = ref.watch(sharedPreferencesProvider);
  if (ref.watch(firebaseAvailableProvider)) {
    final repository = FirebaseSessionRepository(
      ref.watch(firebaseAuthProvider),
      preferences,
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

final currentUserProvider = Provider<AppUser>((ref) {
  ref.watch(sessionStatusProvider);
  return ref.watch(sessionRepositoryProvider).currentUser;
});

final signInAsGuestUseCaseProvider = Provider<SignInAsGuestUseCase>(
  (ref) => SignInAsGuestUseCase(ref.watch(sessionRepositoryProvider)),
);

final signInWithEmailUseCaseProvider = Provider<SignInWithEmailUseCase>(
  (ref) => SignInWithEmailUseCase(ref.watch(sessionRepositoryProvider)),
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

/// Progreso del jugador, para la cabecera y cualquier pantalla.
final playerProgressProvider = StreamProvider<PlayerProgress>((ref) {
  final uid = ref.watch(currentUserProvider).uid;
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
