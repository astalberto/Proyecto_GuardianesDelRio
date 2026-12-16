import 'package:cloud_firestore/cloud_firestore.dart';

/// Un tramo de `riverFlows/{tramo}` tal como lo guardó el backend.
typedef ServerRiverFlow = ({
  String id,
  String riverId,
  String label,
  List<String> sectorIds,
  List<DateTime> times,
  List<double> flows,
  double watch,
  double warning,
  DateTime updatedAt,
});

/// `riverFlows/` en Firestore (ADR-0039): lo escribe la vigilancia de crecidas
/// en cada pasada y lo lee cualquiera con sesión. Firestore lo guarda en el
/// teléfono, así que sin conexión se ve el último, con su fecha.
final class RiverFlowFirestoreDataSource {
  const RiverFlowFirestoreDataSource(this._firestore);

  final FirebaseFirestore _firestore;

  static const _maxReaches = 20;

  Stream<List<ServerRiverFlow>> watchAll() => _firestore
      .collection('riverFlows')
      .orderBy('order')
      .limit(_maxReaches)
      .snapshots()
      .map(
        (snapshot) => [
          for (final doc in snapshot.docs) ?_fromDoc(doc.id, doc.data()),
        ],
      );

  /// `null` si el documento no tiene la forma esperada: se salta, no rompe la
  /// lista entera.
  static ServerRiverFlow? _fromDoc(String id, Map<String, dynamic> data) {
    if (data
        case {
          'riverId': final String riverId,
          'label': final String label,
          'sectorIds': final List<Object?> sectorIds,
          'times': final List<Object?> times,
          'flows': final List<Object?> flows,
          'thresholds': {
            'watch': final num watch,
            'warning': final num warning,
          },
          'updatedAt': final Timestamp updatedAt,
        }
        when times.length == flows.length &&
            times.every((time) => time is Timestamp) &&
            flows.every((flow) => flow is num) &&
            watch > 0 &&
            warning > watch) {
      return (
        id: id,
        riverId: riverId,
        label: label,
        sectorIds: [...sectorIds.whereType<String>()],
        times: [for (final time in times) (time! as Timestamp).toDate()],
        flows: [for (final flow in flows) (flow! as num).toDouble()],
        watch: watch.toDouble(),
        warning: warning.toDouble(),
        updatedAt: updatedAt.toDate(),
      );
    }
    return null;
  }
}
