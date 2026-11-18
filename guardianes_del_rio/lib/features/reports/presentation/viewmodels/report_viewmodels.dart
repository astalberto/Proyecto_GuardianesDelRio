import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/domain/entities/sector.dart';
import '../../../../core/error/failure.dart';
import '../../domain/entities/report.dart';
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
  });

  final List<Sector> sectors;
  final ReportCategory? category;
  final String? sectorId;
  final String description;

  /// "Estoy en un lugar seguro y con una persona adulta" (estándar §10).
  final bool safetyConfirmed;
  final bool submitting;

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
      description.trim().length <= maxReportDescription &&
      !submitting;

  NewReportState _copy({
    ReportCategory? category,
    String? sectorId,
    String? description,
    bool? safetyConfirmed,
    bool? submitting,
  }) => NewReportState(
    sectors: sectors,
    category: category ?? this.category,
    sectorId: sectorId ?? this.sectorId,
    description: description ?? this.description,
    safetyConfirmed: safetyConfirmed ?? this.safetyConfirmed,
    submitting: submitting ?? this.submitting,
  );
}

/// ViewModel del formulario. [initialSectorId] llega del mapa o de la ficha
/// del sector, ya elegido.
class NewReportViewModel extends AsyncNotifier<NewReportState> {
  NewReportViewModel(this.initialSectorId);

  final String? initialSectorId;

  @override
  Future<NewReportState> build() async {
    final sectors = await ref.watch(getReportSectorsUseCaseProvider)();
    final known = sectors.any((sector) => sector.id == initialSectorId);
    return NewReportState(
      sectors: sectors,
      sectorId: known ? initialSectorId : null,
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
    state = AsyncData(current._copy(submitting: true));
    try {
      final report = await ref.read(createReportUseCaseProvider)(
        NewReport(
          category: category,
          sectorId: sector.id,
          sectorName: sector.name,
          description: current.description,
        ),
      );
      if (ref.mounted) state = AsyncData(current);
      return report;
    } on Failure {
      if (ref.mounted) state = AsyncData(current);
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
