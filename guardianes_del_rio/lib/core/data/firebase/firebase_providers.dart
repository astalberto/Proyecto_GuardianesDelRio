import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_config.dart';

// Lo único de la app que conoce los SDK de Firebase, junto con las clases de
// este directorio (CLAUDE.md, regla 1). La raíz de composición
// (`core_providers.dart`) decide con [firebaseAvailableProvider] si usa
// Firebase o el modo local (ADR-0020).

/// `true` cuando `main.dart` inicializó Firebase (Android e iOS con `.env`).
/// En la web de desarrollo y en las pruebas es `false`.
final firebaseAvailableProvider = Provider<bool>((ref) {
  try {
    return Firebase.apps.isNotEmpty;
  } on Object {
    return false;
  }
});

final firebaseAuthProvider = Provider<FirebaseAuth>(
  (ref) => FirebaseAuth.instance,
);

final firestoreProvider = Provider<FirebaseFirestore>(
  (ref) => FirebaseFirestore.instance,
);

/// ID token del usuario con la sesión abierta, para la API (`Bearer`). Con
/// [refresh], uno nuevo aunque el guardado no haya vencido.
Future<String?> firebaseIdToken(FirebaseAuth auth, {required bool refresh}) =>
    auth.currentUser?.getIdToken(refresh) ?? Future.value();

/// Conecta Auth (9099) y Firestore (8080) al Emulator Suite si se definió
/// `FIREBASE_EMULATOR_HOST`. Se llama una vez, justo después de
/// `Firebase.initializeApp` y antes de cualquier lectura. Se ignora en prod.
///
/// El host se usa tal cual: sin `automaticHostMapping`, FlutterFire cambia
/// `127.0.0.1` por `10.0.2.2` en Android, que solo existe en el emulador de
/// Android, y un teléfono por USB con `adb reverse` no llega a nada. En el
/// emulador de Android se pasa `10.0.2.2` explícitamente.
Future<void> connectFirebaseEmulators() async {
  final host = AppConfig.firebaseEmulatorHost;
  if (host.isEmpty || AppConfig.isProd) return;
  await FirebaseAuth.instance.useAuthEmulator(
    host,
    9099,
    automaticHostMapping: false,
  );
  FirebaseFirestore.instance.useFirestoreEmulator(
    host,
    8080,
    automaticHostMapping: false,
  );
}
