import 'package:cloud_firestore/cloud_firestore.dart';

/// Una alerta de `alerts/{id}` tal como la guardó el backend. `source` es
/// `geoglows` para un pronóstico de caudal (ADR-0031) e `inamhi` para una
/// advertencia oficial (ADR-0032); los campos del pico solo vienen en el
/// primero y los de la advertencia solo en el segundo.
typedef ServerFloodAlert = ({
  String id,
  String source,
  String label,
  String level,
  String? riverId,
  double? peakFlow,
  DateTime? peakAt,
  DateTime? startsAt,
  String? issuer,
  String? instruction,
  String? url,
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
    final (label, level, createdAt, expiresAt) = (
      data['label'],
      data['level'],
      data['createdAt'],
      data['expiresAt'],
    );
    if (label is! String ||
        level is! String ||
        createdAt is! Timestamp ||
        expiresAt is! Timestamp) {
      return null;
    }
    final source = data['source'] is String
        ? data['source'] as String
        : 'geoglows';
    final (riverId, peakFlow, peakAt) = (
      data['riverId'],
      data['peakFlow'],
      data['peakAt'],
    );
    // Un pronóstico sin su pico no se puede explicar: se salta.
    if (source == 'geoglows' &&
        (riverId is! String || peakFlow is! num || peakAt is! Timestamp)) {
      return null;
    }
    final (startsAt, issuer, sectors) = (
      data['startsAt'],
      data['issuer'],
      data['sectorIds'],
    );
    final (instruction, url) = (data['instruction'], data['url']);
    return (
      id: id,
      source: source,
      label: label,
      level: level,
      riverId: riverId is String ? riverId : null,
      peakFlow: peakFlow is num ? peakFlow.toDouble() : null,
      peakAt: peakAt is Timestamp ? peakAt.toDate() : null,
      startsAt: startsAt is Timestamp ? startsAt.toDate() : null,
      issuer: issuer is String ? issuer : null,
      instruction: instruction is String && instruction.trim().isNotEmpty
          ? instruction.trim()
          : null,
      url: url is String ? url : null,
      createdAt: createdAt.toDate(),
      expiresAt: expiresAt.toDate(),
      sectorIds: sectors is List ? [...sectors.whereType<String>()] : const [],
    );
  }
}
