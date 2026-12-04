import '../../../../core/domain/entities/report_category.dart';
import '../../../../core/error/failure.dart';
import '../../domain/public_report.dart';
import '../datasources/public_report_firestore_datasource.dart';

final class FirestorePublicReportRepository implements PublicReportRepository {
  const FirestorePublicReportRepository(this._source);

  final PublicReportFirestoreDataSource _source;

  @override
  Future<List<PublicReport>> getApproved() async {
    final List<ServerPublicReport> found;
    try {
      found = await _source.getRecent();
    } on Object catch (error) {
      throw NetworkFailure('No se pudo leer la capa de reportes: $error');
    }
    return [for (final item in found) ?_toReport(item)];
  }

  /// Solo aprobados y atendidos, con una categoría conocida.
  static PublicReport? _toReport(ServerPublicReport item) {
    if (item.status != 'approved' && item.status != 'resolved') return null;
    final ReportCategory category;
    try {
      category = ReportCategory.fromId(item.category);
    } on ArgumentError {
      return null;
    }
    return PublicReport(
      category: category,
      sectorId: item.sectorId,
      resolved: item.status == 'resolved',
      updatedAt: item.updatedAt.toLocal(),
    );
  }
}

/// Sin Firebase o en el modo local: no hay capa de reportes.
final class EmptyPublicReportRepository implements PublicReportRepository {
  const EmptyPublicReportRepository();

  @override
  Future<List<PublicReport>> getApproved() async => const [];
}
