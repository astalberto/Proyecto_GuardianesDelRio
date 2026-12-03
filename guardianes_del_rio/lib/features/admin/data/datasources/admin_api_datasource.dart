import '../../../../core/data/api/api_client.dart';

/// Las rutas `/admin` de la API (API_CONTRACTS §4, ADR-0029). Lanza
/// [ApiException].
final class AdminApiDataSource {
  const AdminApiDataSource(this._client);

  final ApiClient _client;

  Future<Map<String, dynamic>> reports({String? status}) =>
      _client.get('/admin/reports', query: {'status': status, 'limit': '500'});

  Future<void> deleteReport(String reportId) =>
      _client.delete('/admin/reports/${Uri.encodeComponent(reportId)}');

  /// Cambia el estado (ADR-0030). Devuelve el reporte completo.
  Future<Map<String, dynamic>> moderateReport(String reportId, String status) =>
      _client.patch(
        '/admin/reports/${Uri.encodeComponent(reportId)}',
        body: {'status': status},
      );

  Future<Map<String, dynamic>> users() =>
      _client.get('/admin/users', query: {'limit': '1000'});

  Future<void> deleteUser(String uid) =>
      _client.delete('/admin/users/${Uri.encodeComponent(uid)}');

  Future<Map<String, dynamic>> quizzes() => _client.get('/admin/quizzes');

  /// Solo manda los comentarios que tienen texto: los demás no se tocan.
  Future<Map<String, dynamic>> updateQuestion(
    String lessonId,
    String questionId, {
    required String text,
    required List<String> options,
    required int correctIndex,
    String? feedbackCorrect,
    String? feedbackWrong,
  }) => _client.patch(
    '/admin/quizzes/${Uri.encodeComponent(lessonId)}'
    '/questions/${Uri.encodeComponent(questionId)}',
    body: {
      'text': text,
      'options': options,
      'correctIndex': correctIndex,
      'feedbackCorrect': ?feedbackCorrect,
      'feedbackWrong': ?feedbackWrong,
    },
  );

  Future<Map<String, dynamic>> activities() => _client.get('/admin/games');

  Future<Map<String, dynamic>> setActivityEnabled(
    String activityId,
    bool enabled,
  ) => _client.patch(
    '/admin/games/activities/${Uri.encodeComponent(activityId)}',
    body: {'enabled': enabled},
  );
}
