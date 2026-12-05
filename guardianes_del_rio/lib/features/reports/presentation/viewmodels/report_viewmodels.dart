import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/domain/entities/sector.dart';
import '../../../../core/error/failure.dart';
import '../../domain/entities/my_reports_summary.dart';
import '../../domain/entities/report.dart';
import '../../domain/repositories/report_photo_repository.dart';
import '../../domain/usecases/report_usecases.dart';
import '../../reports_providers.dart';

/// Borrador del formulario de reporte.
final class NewReportState {
  const NewReportState({
    required this.sectors,
    this.category,
    this.sectorId,
    this.description = '',
    this.safetyConfirmed = false,
    this.submitting = false,
    this.photosAvailable = false,
    this.photoPath,
    this.pickingPhoto = false,
  });

  final List<Sector> sectors;
  final ReportCategory? category;
  final String? sectorId;
  final String description;

  /// "Estoy en un lugar seguro" (estándar §10 y E-02).
  final bool safetyConfirmed;
  final bool submitting;

  /// Si se pueden tomar fotos aquí (no en la web de desarrollo).
  final bool photosAvailable;

  /// La foto elegida, ya copiada en el teléfono.
  final String? photoPath;

  /// La cámara o la galería están abiertas.
  final bool pickingPhoto;

  /// Falta la foto: es obligatoria salvo en "Mal olor" (ADR-0023).
  bool get needsPhoto {
    final category = this.category;
    return photosAvailable &&
        category != null &&
        reportNeedsPhoto(category) &&
        photoPath == null;
  }

  Sector? get sector {
    for (final sector in sectors) {
      if (sector.id == sectorId) return sector;
    }
    return null;
  }

  bool get canSubmit =>
      category != null &&
      sector != null &&
      safetyConfirmed &&
      !needsPhoto &&
      description.trim().length <= maxReportDescription &&
      !submitting &&
      !pickingPhoto;

  NewReportState _copy({
    ReportCategory? category,
    String? sectorId,
    String? description,
    bool? safetyConfirmed,
    bool? submitting,
    String? photoPath,
    bool clearPhoto = false,
    bool? pickingPhoto,
  }) => NewReportState(
    sectors: sectors,
    category: category ?? this.category,
    sectorId: sectorId ?? this.sectorId,
    description: description ?? this.description,
    safetyConfirmed: safetyConfirmed ?? this.safetyConfirmed,
    submitting: submitting ?? this.submitting,
    photosAvailable: photosAvailable,
    photoPath: clearPhoto ? null : photoPath ?? this.photoPath,
    pickingPhoto: pickingPhoto ?? this.pickingPhoto,
  );
}

/// ViewModel del formulario. [initialSectorId] llega del mapa o de la ficha
/// del sector, ya elegido.
class NewReportViewModel extends AsyncNotifier<NewReportState> {
  NewReportViewModel(this.initialSectorId);

  final String? initialSectorId;

  /// La copia de la foto que es de este borrador: se borra si se sale sin
  /// enviarla. Al enviarse pasa al repositorio (`null`).
  String? _draftPhoto;

  @override
  Future<NewReportState> build() async {
    final photos = ref.watch(reportPhotoUseCasesProvider);
    // Si se sale sin enviar, la copia de la foto no se queda en el teléfono.
    ref.onDispose(() {
      if (_draftPhoto case final photo?) photos.discard(photo);
    });
    final sectors = await ref.watch(getReportSectorsUseCaseProvider)();
    final known = sectors.any((sector) => sector.id == initialSectorId);
    return NewReportState(
      sectors: sectors,
      sectorId: known ? initialSectorId : null,
      photosAvailable: photos.isAvailable,
    );
  }

  void _update(NewReportState Function(NewReportState) change) {
    final current = state.value;
    if (current == null || current.submitting) return;
    state = AsyncData(change(current));
  }

  void selectCategory(ReportCategory category) =>
      _update((current) => current._copy(category: category));

  void selectSector(String sectorId) =>
      _update((current) => current._copy(sectorId: sectorId));

  void setDescription(String text) =>
      _update((current) => current._copy(description: text));

  void setSafetyConfirmed(bool confirmed) =>
      _update((current) => current._copy(safetyConfirmed: confirmed));

  /// Toma o elige la foto. Devuelve un mensaje si no se pudo (sin permiso);
  /// `null` si quedó o si se canceló.
  Future<String?> pickPhoto(PhotoSource source) async {
    final current = state.value;
    if (current == null || current.submitting || current.pickingPhoto) {
      return null;
    }
    state = AsyncData(current._copy(pickingPhoto: true));
    final photos = ref.read(reportPhotoUseCasesProvider);
    try {
      final picked = await photos.pick(source);
      if (!ref.mounted) {
        if (picked != null) await photos.discard(picked);
        return null;
      }
      final latest = state.value ?? current;
      if (picked == null) {
        state = AsyncData(latest._copy(pickingPhoto: false));
        return null;
      }
      final previous = latest.photoPath;
      _draftPhoto = picked;
      state = AsyncData(latest._copy(photoPath: picked, pickingPhoto: false));
      if (previous != null) await photos.discard(previous);
      return null;
    } on Failure catch (failure) {
      if (ref.mounted) {
        state = AsyncData((state.value ?? current)._copy(pickingPhoto: false));
      }
      return failure.message;
    }
  }

  /// Quita la foto elegida y borra su copia.
  Future<void> removePhoto() async {
    final current = state.value;
    final photo = current?.photoPath;
    if (current == null || photo == null || current.submitting) return;
    _draftPhoto = null;
    state = AsyncData(current._copy(clearPhoto: true));
    await ref.read(reportPhotoUseCasesProvider).discard(photo);
  }

  /// Envía el reporte. Devuelve `null` si no se pudo: el borrador se queda.
  Future<Report?> submit() async {
    final current = state.value;
    final (category, sector) = (current?.category, current?.sector);
    if (current == null ||
        !current.canSubmit ||
        category == null ||
        sector == null) {
      return null;
    }
    final photos = ref.read(reportPhotoUseCasesProvider);
    state = AsyncData(current._copy(submitting: true));
    // Desde aquí la foto es del reporte: la borra el repositorio al enviarlo.
    // En "Mal olor" no se envía, así que sigue siendo del borrador.
    if (reportNeedsPhoto(category)) _draftPhoto = null;
    try {
      final report = await ref.read(createReportUseCaseProvider)(
        NewReport(
          category: category,
          sectorId: sector.id,
          sectorName: sector.name,
          description: current.description,
          photoPath: current.photoPath,
        ),
      );
      if (ref.mounted) state = AsyncData(current);
      return report;
    } on Failure {
      // Un rechazo de la API ya borró la copia de la foto: se vuelve a elegir.
      if (current.photoPath case final photo?) {
        await photos.discard(photo);
      }
      if (ref.mounted) state = AsyncData(current._copy(clearPhoto: true));
      return null;
    }
  }
}

final newReportViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<NewReportViewModel, NewReportState, String?>(
      NewReportViewModel.new,
    );

/// Mis reportes, en vivo.
class MyReportsViewModel extends StreamNotifier<List<Report>> {
  @override
  Stream<List<Report>> build() => ref.watch(watchMyReportsUseCaseProvider)();
}

final myReportsViewModelProvider =
    StreamNotifierProvider.autoDispose<MyReportsViewModel, List<Report>>(
      MyReportsViewModel.new,
    );

/// Resumen de los reportes propios (ADR-0036), para Inicio y Perfil.
final myReportsSummaryProvider =
    Provider.autoDispose<AsyncValue<MyReportsSummary>>(
      (ref) =>
          ref.watch(myReportsViewModelProvider).whenData(MyReportsSummary.of),
    );
