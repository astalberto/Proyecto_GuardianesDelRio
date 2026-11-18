import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_providers.dart';
import 'data/repositories/local_report_repository.dart';
import 'domain/repositories/report_repository.dart';
import 'domain/usecases/report_usecases.dart';

// Composición de dependencias de reports (ADR-0012). MVP local (ADR-0016):
// los reportes se guardan en el teléfono hasta que exista `POST /reports`.

final reportRepositoryProvider = Provider<ReportRepository>((ref) {
  final repository = LocalReportRepository(
    ref.watch(sharedPreferencesProvider),
    ref.watch(sessionRepositoryProvider),
  );
  ref.onDispose(repository.dispose);
  return repository;
});

final createReportUseCaseProvider = Provider<CreateReportUseCase>(
  (ref) => CreateReportUseCase(ref.watch(reportRepositoryProvider)),
);

final watchMyReportsUseCaseProvider = Provider<WatchMyReportsUseCase>(
  (ref) => WatchMyReportsUseCase(
    ref.watch(reportRepositoryProvider),
    ref.watch(sessionRepositoryProvider),
  ),
);

final getReportSectorsUseCaseProvider = Provider<GetReportSectorsUseCase>(
  (ref) => GetReportSectorsUseCase(ref.watch(riverRepositoryProvider)),
);
