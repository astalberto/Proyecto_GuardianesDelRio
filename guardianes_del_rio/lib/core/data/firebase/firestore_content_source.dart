import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../content/content_source.dart';

/// Sectores y juegos desde Firestore, con lo empaquetado como respaldo
/// (ADR-0021). Firestore guarda la misma forma que el contenido empaquetado.
///
/// Usa Firestore para una colección solo si **todos** sus documentos traen el
/// `schemaVersion` del contenido empaquetado: un documento con la forma vieja
/// se puede leer sin errores y llegaría incompleto (sin la descripción de una
/// actividad, sin la lección de una trivia). Si no coincide, si falla o si no
/// hay conexión ni caché, devuelve lo empaquetado y lo registra una vez.
final class FirestoreContentSource implements ContentSource {
  FirestoreContentSource(
    this._firestore,
    this._bundled, {
    this.timeout = const Duration(seconds: 8),
  });

  /// Lo que se lee de Firestore. El resto (ríos, trazado, reglas) siempre es
  /// el contenido empaquetado.
  static const collections = {'sectors', 'games'};

  final FirebaseFirestore _firestore;
  final ContentSource _bundled;
  final Duration timeout;
  final Set<String> _reported = {};

  @override
  Future<Object?> load(String name) async {
    final bundled = await _bundled.load(name);
    if (!collections.contains(name) || bundled is! List) return bundled;
    final expected = _versionOf(bundled);
    try {
      final snapshot = await _firestore.collection(name).get().timeout(timeout);
      final documents = [for (final doc in snapshot.docs) doc.data()];
      if (documents.isEmpty) {
        _report(name, 'la colección está vacía');
      } else if (documents.every((doc) => doc['schemaVersion'] == expected)) {
        return documents;
      } else {
        _report(name, 'no todos los documentos traen schemaVersion $expected');
      }
    } on FirebaseException catch (error) {
      _report(name, 'Firestore respondió ${error.code}');
    } on TimeoutException {
      _report(name, 'Firestore no respondió a tiempo');
    }
    return bundled;
  }

  static Object? _versionOf(List<Object?> documents) =>
      documents.isEmpty ? null : (documents.first as Map)['schemaVersion'];

  void _report(String name, String reason) {
    if (_reported.add(name)) {
      debugPrint('Contenido "$name": $reason. Se usa el empaquetado.');
    }
  }
}
