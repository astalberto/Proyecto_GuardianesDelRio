import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/core_providers.dart';
import 'core/data/firebase/firebase_options_dev.dart' as dev;
import 'core/data/firebase/firebase_providers.dart';
import 'core/error/retry_policy.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  // La config de dev sale de .env (ADR-0013); la de prod solo existirá en CI.
  if (AppConfig.isProd) {
    throw UnsupportedError('firebase_options de prod solo se generan en CI');
  }
  final options = _devFirebaseOptions();
  if (options != null) {
    await Firebase.initializeApp(options: options);
    await connectFirebaseEmulators();
  }
  final preferences = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      retry: appRetryPolicy,
      overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
      child: const GuardianesApp(),
    ),
  );
}

/// Opciones del proyecto `dev`. La config web todavía no existe (la genera
/// FlutterFire CLI en F0.1): mientras tanto, `flutter run -d chrome` arranca
/// sin Firebase y las features usan sus fakes. En Android e iOS un error de
/// configuración sí detiene la app.
FirebaseOptions? _devFirebaseOptions() {
  try {
    return dev.DefaultFirebaseOptions.currentPlatform;
  } on UnsupportedError {
    if (!kIsWeb) rethrow;
    debugPrint('Firebase no está configurado para web: se usan los fakes.');
    return null;
  }
}
