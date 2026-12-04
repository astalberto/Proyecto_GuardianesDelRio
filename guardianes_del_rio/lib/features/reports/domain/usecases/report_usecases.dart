import '../../../../core/domain/entities/sector.dart';
import '../../../../core/domain/repositories/river_repository.dart';
import '../../../../core/domain/repositories/session_repository.dart';
import '../../../../core/error/failure.dart';
import '../entities/report.dart';
import '../repositories/report_photo_repository.dart';
import '../repositories/report_repository.dart';

/// Máximo de la descripción (DATA_MODEL.md, Report).
const maxReportDescription = 500;

/// Crea un reporte. Valida lo mismo que validará la API: descripción de hasta
/// 500 caracteres; vacía cuenta como sin descripción.
final class CreateReportUseCase {
  const CreateReportUseCase(this._reports);

  final ReportRepository _reports;

  Future<Report> call(NewReport draft) async {
    final description = draft.description?.trim();
    if (description != null && description.length > maxReportDescription) {
      throw const ValidationFailure(
        'La descripción supera los $maxReportDescription caracteres',
      );
    }
    return _reports.createReport(
      NewReport(
        category: draft.category,
        sectorId: draft.sectorId,
        sectorName: draft.sectorName,
        description: description == null || description.isEmpty
            ? null
            : description,
        // Sin foto en "Mal olor": si quedó una de antes, no se envía.
        photoPath: reportNeedsPhoto(draft.category) ? draft.photoPath : null,
      ),
    );
  }
}

/// Toma o elige la foto del reporte, y borra la que se cambia o se deja.
final class ReportPhotoUseCases {
  const ReportPhotoUseCases(this._photos);

  final ReportPhotoRepository _photos;

  bool get isAvailable => _photos.isAvailable;

  /// La foto nueva, o `null` si se canceló. Falla con [Failure] si no hay
  /// permiso de cámara o no se pudo copiar.
  Future<String?> pick(PhotoSource source) => _photos.pick(source);

  Future<void> discard(String path) => _photos.discard(path);
}

/// Reportes del usuario actual, en vivo.
final class WatchMyReportsUseCase {
  const WatchMyReportsUseCase(this._reports, this._session);

  final ReportRepository _reports;
  final SessionRepository _session;

  Stream<List<Report>> call() =>
      _reports.watchMyReports(_session.currentUser.uid);
}

/// Sectores donde se puede reportar, en el orden del río.
final class GetReportSectorsUseCase {
  const GetReportSectorsUseCase(this._rivers);

  final RiverRepository _rivers;

  Future<List<Sector>> call() => _rivers.getSectors();
}
