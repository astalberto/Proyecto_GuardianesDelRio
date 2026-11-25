import 'package:envied/envied.dart';

part 'env.g.dart';

/// Claves y configuración del cliente, leídas de `.env` al compilar con
/// `envied` (ADR-0013).
///
/// `.env` y `env.g.dart` nunca se commitean; la plantilla es `.env.example`.
/// Después de editar `.env`: `dart run build_runner build
/// --delete-conflicting-outputs`. Si falta una variable obligatoria, la
/// generación falla y dice cuál.
///
/// Los valores van ofuscados en el binario, lo que solo dificulta extraerlos:
/// todo lo que viaja en una app cliente se puede leer. La protección real son
/// las restricciones de cada clave en Google Cloud y las reglas de Firestore.
@Envied(path: '.env', useConstantCase: true, obfuscate: true)
abstract final class Env {
  // Firebase, proyecto `dev`.
  @EnviedField()
  static final String firebaseProjectId = _Env.firebaseProjectId;

  @EnviedField()
  static final String firebaseMessagingSenderId =
      _Env.firebaseMessagingSenderId;

  @EnviedField()
  static final String firebaseStorageBucket = _Env.firebaseStorageBucket;

  @EnviedField()
  static final String firebaseAndroidApiKey = _Env.firebaseAndroidApiKey;

  @EnviedField()
  static final String firebaseAndroidAppId = _Env.firebaseAndroidAppId;

  @EnviedField()
  static final String firebaseIosApiKey = _Env.firebaseIosApiKey;

  @EnviedField()
  static final String firebaseIosAppId = _Env.firebaseIosAppId;

  @EnviedField()
  static final String firebaseIosBundleId = _Env.firebaseIosBundleId;

  /// Token público de Mapbox (Sprint 4). Opcional mientras no haya mapa.
  @EnviedField(optional: true)
  static final String? mapboxToken = _Env.mapboxToken;

  /// ID de cliente web del proyecto (`client_type: 3` de
  /// `google-services.json`), para Google Sign-In (ADR-0026). Sin él la app
  /// no ofrece entrar con Google en el teléfono.
  @EnviedField(optional: true)
  static final String? googleServerClientId = _Env.googleServerClientId;
}
