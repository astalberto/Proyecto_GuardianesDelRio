import 'package:cloud_firestore/cloud_firestore.dart';

/// Un documento de `publicReports/` tal como lo guardó el backend.
typedef ServerPublicReport = ({
  String category,
  String sectorId,
  String status,
  DateTime updatedAt,
});

/// `publicReports/` (ADR-0035): lo escribe el backend al moderar y lo lee
/// cualquiera con sesión. Con un tope, por la cuota del plan Spark.
final class PublicReportFirestoreDataSource {
  const PublicReportFirestoreDataSource(this._firestore);

  final FirebaseFirestore _firestore;

  static const maxReports = 200;

  Future<List<ServerPublicReport>> getRecent() async {
    final snapshot = await _firestore
        .collection('publicReports')
        .orderBy('updatedAt', descending: true)
        .limit(maxReports)
        .get();
    return [for (final doc in snapshot.docs) ?_fromDoc(doc.data())];
  }

  /// `null` si el documento no tiene la forma esperada: se salta.
  static ServerPublicReport? _fromDoc(Map<String, dynamic> data) {
    if (data case {
      'category': final String category,
      'sectorId': final String sectorId,
      'status': final String status,
      'updatedAt': final Timestamp updatedAt,
    }) {
      return (
        category: category,
        sectorId: sectorId,
        status: status,
        updatedAt: updatedAt.toDate(),
      );
    }
    return null;
  }
}
