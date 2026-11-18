import '../entities/report.dart';

/// Reportes ciudadanos (API_CONTRACTS.md §2). En la API real, `createReport`
/// pide la firma de Cloudinary y llama a `POST /reports`; en el MVP local
/// (ADR-0016) se guardan en el teléfono.
///
/// Lanza un `Failure` si algo falla.
abstract interface class ReportRepository {
  Future<Report> createReport(NewReport draft);

  /// Reportes de [uid], del más nuevo al más viejo, con cada cambio.
  Stream<List<Report>> watchMyReports(String uid);
}
