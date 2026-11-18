import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'config/app_config.dart';
import 'data/content/content_assets.dart';
import 'data/content/river_repository_impl.dart';
import 'data/map/mapbox_river_map.dart';
import 'data/progress/progress_rules.dart';
import 'data/progress/simulated_progress_repository.dart';
import 'data/session/local_session_repository.dart';
import 'domain/entities/app_user.dart';
import 'domain/entities/player_progress.dart';
import 'domain/repositories/progress_event_repository.dart';
import 'domain/repositories/river_repository.dart';
import 'domain/repositories/session_repository.dart';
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

final riverRepositoryProvider = Provider<RiverRepository>(
  (ref) => RiverRepositoryImpl(ref.watch(contentAssetsProvider)),
);

final sessionRepositoryProvider = Provider<SessionRepository>(
  (ref) => LocalSessionRepository(ref.watch(sharedPreferencesProvider)),
);

final currentUserProvider = Provider<AppUser>(
  (ref) => ref.watch(sessionRepositoryProvider).currentUser,
);

final progressRulesProvider = FutureProvider<ProgressRules>((ref) async {
  final json = await ref.watch(contentAssetsProvider).load('gamification');
  return ProgressRules.fromJson(json! as Map<String, dynamic>);
});

final progressEventRepositoryProvider = Provider<ProgressEventRepository>((
  ref,
) {
  final repository = SimulatedProgressRepository(
    loadRules: () => ref.read(progressRulesProvider.future),
    store: PreferencesProgressStore(ref.watch(sharedPreferencesProvider)),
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
