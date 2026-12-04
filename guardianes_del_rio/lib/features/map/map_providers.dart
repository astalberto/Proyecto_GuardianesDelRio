import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_providers.dart';
import '../../core/data/firebase/firebase_providers.dart';
import 'data/datasources/public_report_firestore_datasource.dart';
import 'data/repositories/public_report_repository_impl.dart';
import 'domain/map_content.dart';
import 'domain/public_report.dart';

/// La capa de reportes aprobados (ADR-0035): solo en el modo servidor, con
/// Firebase. En tests se sobreescribe.
final publicReportRepositoryProvider = Provider<PublicReportRepository>((ref) {
  if (!ref.watch(firebaseAvailableProvider) ||
      !ref.watch(serverProgressProvider)) {
    return const EmptyPublicReportRepository();
  }
  return FirestorePublicReportRepository(
    PublicReportFirestoreDataSource(ref.watch(firestoreProvider)),
  );
});

final getMapContentUseCaseProvider = Provider<GetMapContentUseCase>(
  (ref) => GetMapContentUseCase(
    ref.watch(riverRepositoryProvider),
    ref.watch(publicReportRepositoryProvider),
  ),
);
