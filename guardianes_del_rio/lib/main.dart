import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/data/firebase/firebase_options_dev.dart' as dev;
import 'core/error/retry_policy.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Solo la config de dev vive en el repo (SECURITY.md §6); la de prod la
  // genera CI con FlutterFire CLI.
  if (AppConfig.isProd) {
    throw UnsupportedError('firebase_options de prod solo se generan en CI');
  }
  final options = _devFirebaseOptions();
  if (options != null) {
    await Firebase.initializeApp(options: options);
  }
  runApp(const ProviderScope(retry: appRetryPolicy, child: GuardianesApp()));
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
