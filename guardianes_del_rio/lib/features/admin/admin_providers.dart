import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_providers.dart';
import '../../core/error/failure.dart';
import 'data/datasources/admin_api_datasource.dart';
import 'data/repositories/admin_repository_impl.dart';
import 'domain/entities/admin_entities.dart';
import 'domain/repositories/admin_repository.dart';
import 'domain/usecases/admin_usecases.dart';

// Composición de dependencias de admin (ADR-0012, ADR-0029). Solo hay
// administración en el modo servidor: sin API no hay nada que administrar.

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  if (!ref.watch(serverProgressProvider)) return const _NoAdminRepository();
  return AdminRepositoryImpl(AdminApiDataSource(ref.watch(apiClientProvider)));
});

/// `true` si la cuenta abierta es admin. Solo decide qué se ve: la API vuelve a
/// comprobar el rol del token en cada llamada.
final isAdminProvider = Provider<AsyncValue<bool>>(
  (ref) => ref
      .watch(myAccountProvider)
      .whenData((account) => account?.isAdmin ?? false),
);

final getAdminReportsUseCaseProvider = Provider<GetAdminReportsUseCase>(
  (ref) => GetAdminReportsUseCase(ref.watch(adminRepositoryProvider)),
);

final deleteReportUseCaseProvider = Provider<DeleteReportUseCase>(
  (ref) => DeleteReportUseCase(ref.watch(adminRepositoryProvider)),
);

final moderateReportUseCaseProvider = Provider<ModerateReportUseCase>(
  (ref) => ModerateReportUseCase(ref.watch(adminRepositoryProvider)),
);

final getAdminUsersUseCaseProvider = Provider<GetAdminUsersUseCase>(
  (ref) => GetAdminUsersUseCase(ref.watch(adminRepositoryProvider)),
);

final deleteUserUseCaseProvider = Provider<DeleteUserUseCase>(
  (ref) => DeleteUserUseCase(
    ref.watch(adminRepositoryProvider),
    ref.watch(sessionRepositoryProvider),
  ),
);

final getQuizzesUseCaseProvider = Provider<GetQuizzesUseCase>(
  (ref) => GetQuizzesUseCase(ref.watch(adminRepositoryProvider)),
);

final updateQuestionUseCaseProvider = Provider<UpdateQuestionUseCase>(
  (ref) => UpdateQuestionUseCase(ref.watch(adminRepositoryProvider)),
);

final getActivitiesUseCaseProvider = Provider<GetActivitiesUseCase>(
  (ref) => GetActivitiesUseCase(ref.watch(adminRepositoryProvider)),
);

final setActivityEnabledUseCaseProvider = Provider<SetActivityEnabledUseCase>(
  (ref) => SetActivityEnabledUseCase(ref.watch(adminRepositoryProvider)),
);

/// Modo local: no hay API.
final class _NoAdminRepository implements AdminRepository {
  const _NoAdminRepository();

  static Never _unavailable() =>
      throw const ServerFailure('La administración necesita la API');

  @override
  Future<List<AdminReport>> reports({String? status}) async => _unavailable();

  @override
  Future<void> deleteReport(String reportId) async => _unavailable();

  @override
  Future<AdminReport> moderateReport(String reportId, String status) async =>
      _unavailable();

  @override
  Future<List<AdminUser>> users() async => _unavailable();

  @override
  Future<void> deleteUser(String uid) async => _unavailable();

  @override
  Future<List<AdminQuiz>> quizzes() async => _unavailable();

  @override
  Future<AdminQuestion> updateQuestion(
    String lessonId,
    String questionId,
    QuestionEdit edit,
  ) async => _unavailable();

  @override
  Future<List<AdminActivity>> activities() async => _unavailable();

  @override
  Future<AdminActivity> setActivityEnabled(
    String activityId,
    bool enabled,
  ) async => _unavailable();
}
