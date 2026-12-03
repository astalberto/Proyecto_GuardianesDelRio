import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../admin_providers.dart';
import '../../domain/entities/admin_entities.dart';

/// Reportes para el admin, filtrados por estado (`null`: todos).
class AdminReportsViewModel extends AsyncNotifier<List<AdminReport>> {
  AdminReportsViewModel(this.status);

  final String? status;

  @override
  Future<List<AdminReport>> build() =>
      ref.watch(getAdminReportsUseCaseProvider)(status: status);

  /// Lo borra y lo saca de la lista. Devuelve el `Failure` si no se pudo.
  Future<Failure?> delete(String reportId) async {
    try {
      await ref.read(deleteReportUseCaseProvider)(reportId);
    } on Failure catch (failure) {
      return failure;
    }
    final current = state.value;
    if (ref.mounted && current != null) {
      state = AsyncData([
        for (final report in current)
          if (report.id != reportId) report,
      ]);
    }
    return null;
  }

  /// Cambia el estado y pone en la lista el reporte como lo devolvió la API;
  /// si la lista filtra por otro estado, lo saca. Si falla, vuelve a cargar la
  /// lista (el estado pudo quedar guardado aunque algo después fallara) y
  /// devuelve el `Failure`.
  Future<Failure?> moderate(String reportId, String newStatus) async {
    final AdminReport saved;
    try {
      saved = await ref.read(moderateReportUseCaseProvider)(
        reportId,
        newStatus,
      );
    } on Failure catch (failure) {
      if (ref.mounted) ref.invalidateSelf();
      return failure;
    }
    final current = state.value;
    if (ref.mounted && current != null) {
      state = AsyncData([
        for (final report in current)
          if (report.id != reportId)
            report
          else if (status == null || saved.status == status)
            saved,
      ]);
    }
    return null;
  }
}

final adminReportsViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<AdminReportsViewModel, List<AdminReport>, String?>(
      AdminReportsViewModel.new,
    );

/// Las cuentas, de la más nueva a la más vieja.
class AdminUsersViewModel extends AsyncNotifier<List<AdminUser>> {
  @override
  Future<List<AdminUser>> build() => ref.watch(getAdminUsersUseCaseProvider)();

  /// La borra y la saca de la lista. Devuelve el `Failure` si no se pudo.
  Future<Failure?> delete(String uid) async {
    try {
      await ref.read(deleteUserUseCaseProvider)(uid);
    } on Failure catch (failure) {
      return failure;
    }
    final current = state.value;
    if (ref.mounted && current != null) {
      state = AsyncData([
        for (final user in current)
          if (user.uid != uid) user,
      ]);
    }
    return null;
  }
}

final adminUsersViewModelProvider =
    AsyncNotifierProvider.autoDispose<AdminUsersViewModel, List<AdminUser>>(
      AdminUsersViewModel.new,
    );

/// Los quizzes de cada lección, con sus preguntas.
class AdminQuizzesViewModel extends AsyncNotifier<List<AdminQuiz>> {
  @override
  Future<List<AdminQuiz>> build() => ref.watch(getQuizzesUseCaseProvider)();

  /// Guarda la pregunta y la reemplaza en la lista con lo que devolvió la API.
  /// Lanza el `Failure` para que el formulario diga qué pasó.
  Future<void> save(
    String lessonId,
    String questionId,
    QuestionEdit edit,
  ) async {
    final saved = await ref.read(updateQuestionUseCaseProvider)(
      lessonId,
      questionId,
      edit,
    );
    final current = state.value;
    if (!ref.mounted || current == null) return;
    state = AsyncData([
      for (final quiz in current)
        quiz.lessonId != lessonId
            ? quiz
            : AdminQuiz(
                lessonId: quiz.lessonId,
                title: quiz.title,
                questions: [
                  for (final question in quiz.questions)
                    question.id == questionId ? saved : question,
                ],
              ),
    ]);
  }
}

final adminQuizzesViewModelProvider =
    AsyncNotifierProvider.autoDispose<AdminQuizzesViewModel, List<AdminQuiz>>(
      AdminQuizzesViewModel.new,
    );

/// Las actividades de juego y si están habilitadas.
class AdminGamesViewModel extends AsyncNotifier<List<AdminActivity>> {
  @override
  Future<List<AdminActivity>> build() =>
      ref.watch(getActivitiesUseCaseProvider)();

  /// Cambia el interruptor al instante y lo deja como estaba si la API falla.
  /// Devuelve el `Failure` si no se pudo.
  Future<Failure?> setEnabled(
    String activityId, {
    required bool enabled,
  }) async {
    final before = state.value;
    if (before == null) return null;
    state = AsyncData(_with(before, activityId, enabled));
    try {
      final saved = await ref.read(setActivityEnabledUseCaseProvider)(
        activityId,
        enabled: enabled,
      );
      if (ref.mounted) {
        state = AsyncData(
          _with(state.value ?? before, activityId, saved.enabled),
        );
      }
      return null;
    } on Failure catch (failure) {
      if (ref.mounted) state = AsyncData(before);
      return failure;
    }
  }

  static List<AdminActivity> _with(
    List<AdminActivity> activities,
    String activityId,
    bool enabled,
  ) => [
    for (final activity in activities)
      activity.activityId == activityId
          ? activity.withEnabled(enabled)
          : activity,
  ];
}

final adminGamesViewModelProvider =
    AsyncNotifierProvider.autoDispose<AdminGamesViewModel, List<AdminActivity>>(
      AdminGamesViewModel.new,
    );
