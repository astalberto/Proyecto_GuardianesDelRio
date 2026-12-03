import '../../../../core/domain/repositories/session_repository.dart';
import '../../../../core/error/failure.dart';
import '../entities/admin_entities.dart';
import '../repositories/admin_repository.dart';

/// Reportes para el admin, con filtro opcional por estado.
final class GetAdminReportsUseCase {
  const GetAdminReportsUseCase(this._admin);

  final AdminRepository _admin;

  Future<List<AdminReport>> call({String? status}) =>
      _admin.reports(status: status);
}

final class DeleteReportUseCase {
  const DeleteReportUseCase(this._admin);

  final AdminRepository _admin;

  Future<void> call(String reportId) => _admin.deleteReport(reportId);
}

/// Los estados a los que la moderación puede llevar un reporte. "Recibido"
/// no está: un reporte moderado no vuelve atrás (la API también lo rechaza).
const moderationStatuses = ['in_review', 'approved', 'resolved', 'rejected'];

/// Cambia el estado de un reporte. Rechaza antes de enviar un estado que la
/// API no acepta.
final class ModerateReportUseCase {
  const ModerateReportUseCase(this._admin);

  final AdminRepository _admin;

  Future<AdminReport> call(String reportId, String status) async {
    if (!moderationStatuses.contains(status)) {
      throw const ValidationFailure('invalid_status');
    }
    return _admin.moderateReport(reportId, status);
  }
}

final class GetAdminUsersUseCase {
  const GetAdminUsersUseCase(this._admin);

  final AdminRepository _admin;

  Future<List<AdminUser>> call() => _admin.users();
}

/// Borra una cuenta. Un admin no se borra a sí mismo desde aquí: para eso está
/// "Eliminar mi cuenta" en Perfil (la API también lo rechaza).
final class DeleteUserUseCase {
  const DeleteUserUseCase(this._admin, this._session);

  final AdminRepository _admin;
  final SessionRepository _session;

  Future<void> call(String uid) async {
    if (uid == _session.currentUser.uid) {
      throw const ValidationFailure('cannot_delete_self');
    }
    return _admin.deleteUser(uid);
  }
}

final class GetQuizzesUseCase {
  const GetQuizzesUseCase(this._admin);

  final AdminRepository _admin;

  Future<List<AdminQuiz>> call() => _admin.quizzes();
}

/// Largos que acepta la API (`QuestionPatch`).
const maxQuestionText = 300;
const minQuestionOptions = 2;
const maxQuestionOptions = 6;

/// Guarda una pregunta editada. Valida lo mismo que la API, para decirlo antes
/// de enviar: texto, de 2 a 6 opciones sin vacías y una respuesta correcta
/// que apunte a una de ellas. Los comentarios vacíos no se cambian.
final class UpdateQuestionUseCase {
  const UpdateQuestionUseCase(this._admin);

  final AdminRepository _admin;

  Future<AdminQuestion> call(
    String lessonId,
    String questionId,
    QuestionEdit edit,
  ) async {
    final text = edit.text.trim();
    final options = [for (final option in edit.options) option.trim()];
    if (text.isEmpty || text.length > maxQuestionText) {
      throw const ValidationFailure('invalid_text');
    }
    if (options.length < minQuestionOptions ||
        options.length > maxQuestionOptions ||
        options.any((option) => option.isEmpty)) {
      throw const ValidationFailure('invalid_options');
    }
    if (edit.correctIndex < 0 || edit.correctIndex >= options.length) {
      throw const ValidationFailure('invalid_correct_index');
    }
    String? optional(String? value) {
      final trimmed = value?.trim();
      return trimmed == null || trimmed.isEmpty ? null : trimmed;
    }

    return _admin.updateQuestion(
      lessonId,
      questionId,
      QuestionEdit(
        text: text,
        options: options,
        correctIndex: edit.correctIndex,
        feedbackCorrect: optional(edit.feedbackCorrect),
        feedbackWrong: optional(edit.feedbackWrong),
      ),
    );
  }
}

final class GetActivitiesUseCase {
  const GetActivitiesUseCase(this._admin);

  final AdminRepository _admin;

  Future<List<AdminActivity>> call() => _admin.activities();
}

final class SetActivityEnabledUseCase {
  const SetActivityEnabledUseCase(this._admin);

  final AdminRepository _admin;

  Future<AdminActivity> call(String activityId, {required bool enabled}) =>
      _admin.setActivityEnabled(activityId, enabled);
}
