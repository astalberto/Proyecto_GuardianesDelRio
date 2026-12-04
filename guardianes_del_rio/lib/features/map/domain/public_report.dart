import '../../../core/domain/entities/report_category.dart';

/// Un reporte de la capa pública del mapa (ADR-0035): solo qué se vio, en
/// qué sector, si ya se atendió y cuándo lo revisó la moderación. Nunca quién
/// lo envió (regla 7).
final class PublicReport {
  const PublicReport({
    required this.category,
    required this.sectorId,
    required this.resolved,
    required this.updatedAt,
  });

  final ReportCategory category;
  final String sectorId;

  /// "Atendido"; si no, "Aprobado".
  final bool resolved;
  final DateTime updatedAt;

  String get statusLabel => resolved ? 'Atendido' : 'Aprobado';
}

/// La capa de reportes aprobados. Sin Firebase o en el modo local, vacía.
abstract interface class PublicReportRepository {
  /// Los más recientes primero. Lanza un `Failure` si no se pudo leer.
  Future<List<PublicReport>> getApproved();
}
