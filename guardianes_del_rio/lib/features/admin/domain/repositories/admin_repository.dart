import '../entities/admin_entities.dart';

/// Las rutas `/admin` de la API (ADR-0029). La API comprueba en cada llamada
/// que el token traiga el rol `admin`; si no, lanza `AuthFailure`.
///
/// Lanza un `Failure` si algo falla (`NotFoundFailure` si lo pedido ya no
/// existe, `ValidationFailure` si la API rechaza el cambio).
abstract interface class AdminRepository {
  /// Del más nuevo al más viejo. [status] filtra por estado.
  Future<List<AdminReport>> reports({String? status});

  /// Lo borra del todo.
  Future<void> deleteReport(String reportId);

  /// Cambia el estado a [status] (uno de [moderationStatuses]) y devuelve el
  /// reporte como quedó. Aprobar el de una cuenta le suma `report_approved` en
  /// el servidor, una sola vez (ADR-0030).
  Future<AdminReport> moderateReport(String reportId, String status);

  /// De la más nueva a la más vieja.
  Future<List<AdminUser>> users();

  /// Borra sus datos y su cuenta, como "Eliminar mi cuenta".
  Future<void> deleteUser(String uid);

  Future<List<AdminQuiz>> quizzes();

  Future<AdminQuestion> updateQuestion(
    String lessonId,
    String questionId,
    QuestionEdit edit,
  );

  Future<List<AdminActivity>> activities();

  Future<AdminActivity> setActivityEnabled(String activityId, bool enabled);
}
