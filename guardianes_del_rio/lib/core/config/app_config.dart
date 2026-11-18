import 'env.dart';

/// Configuración por ambiente.
///
/// - Parámetros de compilación, no secretos, con `--dart-define` (tienen valor
///   por defecto, así que `flutter run` funciona sin flags):
///   ```sh
///   flutter run --dart-define=FLAVOR=dev \
///     --dart-define=API_BASE_URL=http://localhost:8000
///   ```
/// - Claves y tokens desde `.env`, a través de [Env] (ADR-0013).
///
/// Los secretos nunca se commitean (SECURITY.md §6); en CI llegan desde
/// GitHub Secrets.
abstract final class AppConfig {
  /// `dev` o `prod`. Determina el proyecto Firebase y la API a usar.
  static const flavor = String.fromEnvironment('FLAVOR', defaultValue: 'dev');

  /// URL base de la API FastAPI (sin slash final).
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8000',
  );

  /// Token público de Mapbox (restringido por aplicación en el dashboard);
  /// vacío mientras no haya mapa.
  static String get mapboxToken => (Env.mapboxToken ?? '').trim();

  /// Un token público tiene tres partes: `pk.<carga>.<firma>`. Sirve para avisar
  /// de un `.env` mal copiado, porque Mapbox lo rechaza sin decir por qué y la
  /// app solo muestra el mapa esquemático.
  static bool looksLikeMapboxToken(String token) =>
      RegExp(r'^pk\.[^.\s]+\.[^.\s]+$').hasMatch(token);

  static bool get isProd => flavor == 'prod';
}
