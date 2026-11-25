import 'package:cloud_firestore/cloud_firestore.dart';

/// `users/{uid}` en Firestore (ADR-0026). Las reglas solo dejan leer el
/// propio, y nadie lo escribe desde la app: lo hace la API.
final class FirestoreAccountSource {
  const FirestoreAccountSource(this._firestore);

  final FirebaseFirestore _firestore;

  /// El documento y cada cambio; `null` mientras no exista.
  Stream<Map<String, dynamic>?> watch(String uid) => _firestore
      .doc('users/$uid')
      .snapshots()
      .map((snapshot) => snapshot.exists ? snapshot.data() : null);
}
