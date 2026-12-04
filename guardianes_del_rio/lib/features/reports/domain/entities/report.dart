// La categoría la comparten reportes y el mapa (regla 4): vive en core/.
import '../../../../core/domain/entities/report_category.dart';

export '../../../../core/domain/entities/report_category.dart';

/// Estado del reporte (DATA_MODEL.md, Report.status). Lo cambia la
/// moderación; el cliente nunca lo escribe.
enum ReportStatus {
  received('received', 'Recibido'),
  inReview('in_review', 'En revisión'),
  approved('approved', 'Aprobado'),
  resolved('resolved', 'Atendido'),
  rejected('rejected', 'No publicado');

  const ReportStatus(this.id, this.label);

  final String id;
  final String label;

  static ReportStatus fromId(String id) => values.firstWhere(
    (status) => status.id == id,
    orElse: () => throw ArgumentError.value(id, 'id', 'Estado desconocido'),
  );
}

/// Un paso del historial: a qué estado pasó y cuándo (ADR-0034).
final class ReportStatusChange {
  const ReportStatusChange({required this.status, required this.at});

  final ReportStatus status;
  final DateTime at;
}

/// Reporte ciudadano (RF-07). Ubicación por sector, no GPS: no guarda dónde
/// está el niño (plan §2.4, privacidad).
final class Report {
  const Report({
    required this.id,
    required this.category,
    required this.sectorId,
    required this.sectorName,
    required this.createdAt,
    required this.status,
    this.description,
    this.pending = false,
    this.history = const [],
    this.photoPath,
  });

  final String id;
  final ReportCategory category;
  final String sectorId;
  final String sectorName;
  final String? description;

  /// Cuándo lo hizo el usuario, aunque se haya enviado después.
  final DateTime createdAt;
  final ReportStatus status;

  /// Guardado en el teléfono, esperando conexión para llegar al servidor.
  final bool pending;

  /// Cada cambio de estado con su fecha, del más viejo al más nuevo. Un
  /// reporte anterior al historial (ADR-0034) solo trae "Recibido".
  final List<ReportStatusChange> history;

  /// La foto en el teléfono: la del modo local, o la que espera subirse con
  /// un reporte "Por enviar". Al enviarse se borra del teléfono (ADR-0023).
  final String? photoPath;

  /// Cuándo lo cambió la moderación por última vez; `null` si sigue como
  /// llegó.
  DateTime? get updatedAt {
    final last = history.lastOrNull;
    return last == null || last.status == ReportStatus.received
        ? null
        : last.at;
  }
}

/// Lo que se envía al crear un reporte.
final class NewReport {
  const NewReport({
    required this.category,
    required this.sectorId,
    required this.sectorName,
    this.description,
    this.photoPath,
  });

  final ReportCategory category;
  final String sectorId;
  final String sectorName;
  final String? description;

  /// La foto elegida, ya copiada al almacenamiento de la app.
  final String? photoPath;
}

/// La foto es obligatoria salvo en "Mal olor", que no se fotografía
/// (DATA_MODEL.md, Report.validations).
bool reportNeedsPhoto(ReportCategory category) =>
    category != ReportCategory.smell;
