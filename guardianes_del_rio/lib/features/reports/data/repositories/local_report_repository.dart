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

  List<Report> _read(String uid) {
    final stored = _preferences.getString(_key(uid));
    if (stored == null) return [];
    return [
      for (final item in jsonDecode(stored) as List)
        _fromJson(item as Map<String, dynamic>),
    ];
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
    );
    final reports = [report, ..._read(uid)];
    await _preferences.setString(
      _key(uid),
      jsonEncode([for (final item in reports) _toJson(item)]),
    );
    _changes.add(null);
    return report;
  }

  @override
  Stream<List<Report>> watchMyReports(String uid) async* {
    yield _read(uid);
    await for (final _ in _changes.stream) {
      yield _read(uid);
    }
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
  };

  static Report _fromJson(Map<String, dynamic> json) => Report(
    id: json['id'] as String,
    category: ReportCategory.fromId(json['category'] as String),
    sectorId: json['sectorId'] as String,
    sectorName: json['sectorName'] as String,
    description: json['description'] as String?,
    createdAt: DateTime.parse(json['createdAt'] as String),
    status: ReportStatus.fromId(json['status'] as String),
  );
}
