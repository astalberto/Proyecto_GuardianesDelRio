import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/domain/repositories/session_repository.dart';
import '../../domain/entities/report.dart';
import '../../domain/repositories/report_repository.dart';

/// Reportes guardados en el teléfono (MVP local, ADR-0016). Quedan en
/// "Recibido": sin la API no hay moderación, y la app no finge que la hubo.
/// Con `POST /reports` (RF-07) se reemplaza en `reports_providers.dart`.
final class LocalReportRepository implements ReportRepository {
  LocalReportRepository(
    this._preferences,
    this._session, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final SharedPreferences _preferences;
  final SessionRepository _session;
  final DateTime Function() _clock;
  final _changes = StreamController<void>.broadcast();

  static String _key(String uid) => 'local_reports_v1_$uid';

  /// Reportes de [uid] guardados en el teléfono, del más nuevo al más viejo.
  List<Report> read(String uid) {
    final stored = _preferences.getString(_key(uid));
    if (stored == null) return [];
    return [
      for (final item in jsonDecode(stored) as List)
        _fromJson(item as Map<String, dynamic>),
    ];
  }

  Future<void> _write(String uid, List<Report> reports) async {
    await _preferences.setString(
      _key(uid),
      jsonEncode([for (final item in reports) _toJson(item)]),
    );
    _changes.add(null);
  }

  @override
  Future<Report> createReport(NewReport draft) async {
    final uid = _session.currentUser.uid;
    final now = _clock();
    final report = Report(
      id: 'r${now.microsecondsSinceEpoch}',
      category: draft.category,
      sectorId: draft.sectorId,
      sectorName: draft.sectorName,
      description: draft.description,
      createdAt: now,
      status: ReportStatus.received,
      photoPath: draft.photoPath,
    );
    await save(uid, report);
    return report;
  }

  /// Guarda [report] como el más nuevo de [uid]. `ApiReportRepository` lo usa
  /// para los reportes por enviar y los que ya aceptó la API.
  Future<void> save(String uid, Report report) =>
      _write(uid, [report, ...read(uid)]);

  /// Cambia el reporte [id] por [report], en el mismo lugar.
  Future<void> replace(String uid, String id, Report report) => _write(uid, [
    for (final item in read(uid)) item.id == id ? report : item,
  ]);

  Future<void> remove(String uid, String id) => _write(uid, [
    for (final item in read(uid))
      if (item.id != id) item,
  ]);

  /// Escucha los cambios desde el primer momento y los guarda mientras la
  /// suscripción está en pausa: Riverpod pausa la de una pantalla que quedó
  /// debajo de otra (el centro "Reportar" debajo del formulario, ADR-0037), y
  /// un cambio de esa pausa no se puede perder.
  @override
  Stream<List<Report>> watchMyReports(String uid) {
    StreamSubscription<void>? changes;
    late final StreamController<List<Report>> controller;
    controller = StreamController<List<Report>>(
      onListen: () {
        controller.add(read(uid));
        changes = _changes.stream.listen(
          (_) => controller.add(read(uid)),
          onDone: controller.close,
        );
      },
      onCancel: () => changes?.cancel(),
    );
    return controller.stream;
  }

  void dispose() => _changes.close();

  static Map<String, Object?> _toJson(Report report) => {
    'id': report.id,
    'category': report.category.id,
    'sectorId': report.sectorId,
    'sectorName': report.sectorName,
    'description': report.description,
    'createdAt': report.createdAt.toIso8601String(),
    'status': report.status.id,
    if (report.pending) 'pending': true,
    'photoPath': ?report.photoPath,
  };

  static Report _fromJson(Map<String, dynamic> json) => Report(
    id: json['id'] as String,
    category: ReportCategory.fromId(json['category'] as String),
    sectorId: json['sectorId'] as String,
    sectorName: json['sectorName'] as String,
    description: json['description'] as String?,
    createdAt: DateTime.parse(json['createdAt'] as String),
    status: ReportStatus.fromId(json['status'] as String),
    pending: json['pending'] as bool? ?? false,
    photoPath: json['photoPath'] as String?,
  );
}
