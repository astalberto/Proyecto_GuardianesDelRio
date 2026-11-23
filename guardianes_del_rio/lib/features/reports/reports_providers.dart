import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_providers.dart';
import '../../core/data/firebase/firebase_providers.dart';
import 'data/datasources/report_api_datasource.dart';
import 'data/datasources/report_firestore_datasource.dart';
import 'data/repositories/api_report_repository.dart';
import 'data/repositories/local_report_repository.dart';
import 'domain/repositories/report_repository.dart';
import 'domain/usecases/report_usecases.dart';

// Composición de dependencias de reports (ADR-0012). En el modo local
// (ADR-0016) los reportes se quedan en el teléfono; en el modo servidor se
// envían con `POST /reports` y el teléfono recuerda los aceptados.

final reportRepositoryProvider = Provider<ReportRepository>((ref) {
  final session = ref.watch(sessionRepositoryProvider);
  final saved = LocalReportRepository(
    ref.watch(sharedPreferencesProvider),
    session,
  );
  ref.onDispose(saved.dispose);
  if (!ref.watch(serverProgressProvider)) return saved;
  final rivers = ref.watch(riverRepositoryProvider);
  final repository = ApiReportRepository(
    ReportApiDataSource(ref.watch(apiClientProvider)),
    ReportFirestoreDataSource(ref.watch(firestoreProvider)),
    saved,
    session,
    sectorNames: () async => {
      for (final sector in await rivers.getSectors()) sector.id: sector.name,
    },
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
