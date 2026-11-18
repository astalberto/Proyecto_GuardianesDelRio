import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

import '../../config/env.dart';

/// Opciones del proyecto Firebase `dev`, armadas con los valores de `.env`
/// (ADR-0013).
///
/// Antes este archivo lo generaba FlutterFire CLI con las claves escritas en
/// el código. **No volver a correr `flutterfire configure` sobre él**: las
/// escribiría de nuevo. Si cambian las apps de Firebase, se actualiza `.env`.
abstract final class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    // `main.dart` atrapa este error en web y arranca con los fakes (F0.1).
    if (kIsWeb) {
      throw UnsupportedError(
        'Firebase todavía no está configurado para web (F0.1).',
      );
    }
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => FirebaseOptions(
        apiKey: Env.firebaseAndroidApiKey,
        appId: Env.firebaseAndroidAppId,
        messagingSenderId: Env.firebaseMessagingSenderId,
        projectId: Env.firebaseProjectId,
        storageBucket: Env.firebaseStorageBucket,
      ),
      TargetPlatform.iOS => FirebaseOptions(
        apiKey: Env.firebaseIosApiKey,
        appId: Env.firebaseIosAppId,
        messagingSenderId: Env.firebaseMessagingSenderId,
        projectId: Env.firebaseProjectId,
        storageBucket: Env.firebaseStorageBucket,
        iosBundleId: Env.firebaseIosBundleId,
      ),
      final platform => throw UnsupportedError(
        'Firebase no está configurado para $platform: la app es solo móvil.',
      ),
    };
  }
}
