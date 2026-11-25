import 'env.dart';

/// Configuración por ambiente.
///
/// - Parámetros de compilación, no secretos, con `--dart-define`. Sin flags,
///   `flutter run` arranca en el modo local (ADR-0020):
///   ```sh
///   flutter run --dart-define=FLAVOR=dev \
///     --dart-define=API_BASE_URL=http://10.0.2.2:8000 \
///     --dart-define=FIREBASE_EMULATOR_HOST=10.0.2.2
///   ```
/// - Claves y tokens desde `.env`, a través de [Env] (ADR-0013).
///
/// Los secretos nunca se commitean (SECURITY.md §6); en CI llegan desde
/// GitHub Secrets.
abstract final class AppConfig {
  /// `dev` o `prod`. Determina el proyecto Firebase y la API a usar.
  static const flavor = String.fromEnvironment('FLAVOR', defaultValue: 'dev');

  /// URL base de la API FastAPI (sin slash final). Vacía es el modo local: el
  /// progreso lo calcula `SimulatedProgressRepository` (ADR-0015, ADR-0020).
  static const apiBaseUrl = String.fromEnvironment('API_BASE_URL');

  static bool get hasApi => apiBaseUrl.isNotEmpty;

  /// Host del Firebase Emulator Suite: `10.0.2.2` en el emulador de Android o
  /// `127.0.0.1` con `adb reverse`. Vacío usa el Firebase real. Nunca en prod.
  static const firebaseEmulatorHost = String.fromEnvironment(
    'FIREBASE_EMULATOR_HOST',
  );

  /// Token público de Mapbox (restringido por aplicación en el dashboard);
  /// vacío mientras no haya mapa.
  static String get mapboxToken => (Env.mapboxToken ?? '').trim();

  /// ID de cliente web para Google Sign-In; vacío si no está en `.env`.
  static String get googleServerClientId =>
      (Env.googleServerClientId ?? '').trim();

  /// Un token público tiene tres partes: `pk.<carga>.<firma>`. Sirve para avisar
  /// de un `.env` mal copiado, porque Mapbox lo rechaza sin decir por qué y la
  /// app solo muestra el mapa esquemático.
  static bool looksLikeMapboxToken(String token) =>
      RegExp(r'^pk\.[^.\s]+\.[^.\s]+$').hasMatch(token);

  static bool get isProd => flavor == 'prod';
}
