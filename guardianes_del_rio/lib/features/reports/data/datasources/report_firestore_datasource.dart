import 'package:cloud_firestore/cloud_firestore.dart';

/// Un reporte de `reports/{uid}_{id}` tal como lo guardó el backend.
typedef ServerReport = ({
  String docId,
  String category,
  String sectorId,
  String? description,
  String status,
  DateTime createdAt,
  DateTime? clientCreatedAt,
  List<({String status, DateTime at})> history,
});

/// `reports/` en Firestore (ADR-0025): los reportes del usuario, en vivo. Las
/// reglas solo dejan leer los propios, así que la consulta filtra por `uid`.
/// Sin índice compuesto: se ordenan en la app. Firestore los guarda para
/// mostrarlos sin conexión.
final class ReportFirestoreDataSource {
  const ReportFirestoreDataSource(this._firestore);

  final FirebaseFirestore _firestore;

  Stream<List<ServerReport>> watchMine(String uid) => _firestore
      .collection('reports')
      .where('uid', isEqualTo: uid)
      .snapshots()
      .map(
        (snapshot) => [
          for (final doc in snapshot.docs) ?_fromDoc(doc.id, doc.data()),
        ],
      );

  /// `null` si el documento no tiene la forma esperada: se salta, no rompe
  /// la lista entera.
  static ServerReport? _fromDoc(String id, Map<String, dynamic> data) {
    final (category, sectorId, status, createdAt) = (
      data['category'],
      data['sectorId'],
      data['status'],
      data['createdAt'],
    );
    if (category is! String ||
        sectorId is! String ||
        status is! String ||
        createdAt is! Timestamp) {
      return null;
    }
    final clientCreatedAt = data['clientCreatedAt'];
    return (
      docId: id,
      category: category,
      sectorId: sectorId,
      description: data['description'] as String?,
      status: status,
      createdAt: createdAt.toDate(),
      clientCreatedAt: clientCreatedAt is Timestamp
          ? clientCreatedAt.toDate()
          : null,
      history: [
        if (data['history'] case final List steps)
          for (final step in steps)
            if (step case {
              'status': final String status,
              'at': final Timestamp at,
            })
              (status: status, at: at.toDate()),
      ],
    );
  }
}
