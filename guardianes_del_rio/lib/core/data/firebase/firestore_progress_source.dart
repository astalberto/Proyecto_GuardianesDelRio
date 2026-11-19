import 'package:cloud_firestore/cloud_firestore.dart';

/// `progress/{uid}`: el resumen que escribe solo el backend (ADR-0022). Las
/// reglas dejan leer únicamente el propio. Firestore lo guarda para usarlo
/// sin conexión.
final class FirestoreProgressSource {
  const FirestoreProgressSource(this._firestore);

  final FirebaseFirestore _firestore;

  /// Emite el documento cada vez que cambia, o `null` mientras no exista.
  Stream<Map<String, dynamic>?> watch(String uid) => _firestore
      .doc('progress/$uid')
      .snapshots()
      .map((snapshot) => snapshot.data());
}
