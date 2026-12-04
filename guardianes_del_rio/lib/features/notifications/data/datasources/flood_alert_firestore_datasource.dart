import 'package:cloud_firestore/cloud_firestore.dart';

/// Una alerta de `alerts/{id}` tal como la guardó el backend (ADR-0031).
typedef ServerFloodAlert = ({
  String id,
  String riverId,
  String label,
  String level,
  double peakFlow,
  DateTime peakAt,
  DateTime createdAt,
  DateTime expiresAt,
  List<String> sectorIds,
});

/// `alerts/` en Firestore: las reglas dejan leerlas a cualquiera con sesión.
/// La consulta filtra y ordena por el mismo campo, así que no necesita índice
/// compuesto. Firestore las guarda para mostrarlas sin conexión.
final class FloodAlertFirestoreDataSource {
  const FloodAlertFirestoreDataSource(this._firestore);

  final FirebaseFirestore _firestore;

  static const _maxAlerts = 20;

  Stream<List<ServerFloodAlert>> watchSince(DateTime since) => _firestore
      .collection('alerts')
      .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(since))
      .orderBy('createdAt', descending: true)
      .limit(_maxAlerts)
      .snapshots()
      .map(
        (snapshot) => [
          for (final doc in snapshot.docs) ?_fromDoc(doc.id, doc.data()),
        ],
      );

  /// `null` si el documento no tiene la forma esperada: se salta, no rompe la
  /// lista entera.
  static ServerFloodAlert? _fromDoc(String id, Map<String, dynamic> data) {
    final (riverId, label, level, peakFlow) = (
      data['riverId'],
      data['label'],
      data['level'],
      data['peakFlow'],
    );
    final (peakAt, createdAt, expiresAt) = (
      data['peakAt'],
      data['createdAt'],
      data['expiresAt'],
    );
    if (riverId is! String ||
        label is! String ||
        level is! String ||
        peakFlow is! num ||
        peakAt is! Timestamp ||
        createdAt is! Timestamp ||
        expiresAt is! Timestamp) {
      return null;
    }
    final sectors = data['sectorIds'];
    return (
      id: id,
      riverId: riverId,
      label: label,
      level: level,
      peakFlow: peakFlow.toDouble(),
      peakAt: peakAt.toDate(),
      createdAt: createdAt.toDate(),
      expiresAt: expiresAt.toDate(),
      sectorIds: sectors is List ? [...sectors.whereType<String>()] : const [],
    );
  }
}
