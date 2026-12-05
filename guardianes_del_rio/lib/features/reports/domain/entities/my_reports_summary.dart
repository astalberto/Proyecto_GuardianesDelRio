import 'report.dart';

/// Resumen de los reportes propios para Inicio y Perfil (ADR-0037): cuántos
/// hizo, cuántos esperan a la moderación, cuántos se aprobaron y el último.
final class MyReportsSummary {
  const MyReportsSummary({
    required this.total,
    required this.waiting,
    required this.approved,
    this.latest,
  });

  /// [reports] viene del más nuevo al más viejo (`WatchMyReportsUseCase`).
  factory MyReportsSummary.of(List<Report> reports) => MyReportsSummary(
    total: reports.length,
    waiting: reports.where((report) => report.isWaiting).length,
    approved: reports.where((report) => report.isApproved).length,
    latest: reports.firstOrNull,
  );

  final int total;

  /// "Por enviar", "Recibido" o "En revisión": todavía no hay respuesta.
  final int waiting;

  /// "Aprobado" o "Atendido": la moderación lo publicó en el mapa.
  final int approved;
  final Report? latest;

  bool get isEmpty => total == 0;
}

extension on Report {
  bool get isWaiting =>
      pending ||
      status == ReportStatus.received ||
      status == ReportStatus.inReview;

  bool get isApproved =>
      !pending &&
      (status == ReportStatus.approved || status == ReportStatus.resolved);
}
