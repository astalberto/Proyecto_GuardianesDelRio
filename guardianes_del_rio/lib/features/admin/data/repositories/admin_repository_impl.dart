import '../../../../core/data/api/api_client.dart';
import '../../../../core/error/failure.dart';
import '../../domain/entities/admin_entities.dart';
import '../../domain/repositories/admin_repository.dart';
import '../datasources/admin_api_datasource.dart';

/// [AdminRepository] con la API. Convierte el JSON en entidades y cada
/// [ApiException] en un `Failure` (CLAUDE.md, regla 10).
final class AdminRepositoryImpl implements AdminRepository {
  const AdminRepositoryImpl(this._api);

  final AdminApiDataSource _api;

  @override
  Future<List<AdminReport>> reports({String? status}) => _guard(() async {
    final json = await _api.reports(status: status);
    return [for (final item in _list(json, 'reports')) _report(item)];
  });

  @override
  Future<void> deleteReport(String reportId) =>
      _guard(() => _api.deleteReport(reportId));

  @override
  Future<AdminReport> moderateReport(String reportId, String status) =>
      _guard(() async => _report(await _api.moderateReport(reportId, status)));

  @override
  Future<List<AdminUser>> users() => _guard(() async {
    final json = await _api.users();
    return [for (final item in _list(json, 'users')) _user(item)];
  });

  @override
  Future<void> deleteUser(String uid) => _guard(() => _api.deleteUser(uid));

  @override
  Future<List<AdminQuiz>> quizzes() => _guard(() async {
    final json = await _api.quizzes();
    return [
      for (final quiz in _list(json, 'quizzes'))
        AdminQuiz(
          lessonId: quiz['lessonId'] as String,
          title: quiz['title'] as String,
          questions: [
            for (final question in _list(quiz, 'questions'))
              _question(question),
          ],
        ),
    ];
  });

  @override
  Future<AdminQuestion> updateQuestion(
    String lessonId,
    String questionId,
    QuestionEdit edit,
  ) => _guard(() async {
    final json = await _api.updateQuestion(
      lessonId,
      questionId,
      text: edit.text,
      options: edit.options,
      correctIndex: edit.correctIndex,
      feedbackCorrect: edit.feedbackCorrect,
      feedbackWrong: edit.feedbackWrong,
    );
    return _question(json);
  });

  @override
  Future<List<AdminActivity>> activities() => _guard(() async {
    final json = await _api.activities();
    return [for (final item in _list(json, 'activities')) _activity(item)];
  });

  @override
  Future<AdminActivity> setActivityEnabled(String activityId, bool enabled) =>
      _guard(
        () async =>
            _activity(await _api.setActivityEnabled(activityId, enabled)),
      );

  static Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on ApiException catch (error) {
      throw error.toFailure();
    } on TypeError {
      // La API respondió algo con otra forma: no es culpa de quien la usa.
      throw const ServerFailure('Respuesta inesperada de la API');
    }
  }

  static List<Map<String, dynamic>> _list(
    Map<String, dynamic> json,
    String key,
  ) => [for (final item in json[key] as List) item as Map<String, dynamic>];

  static AdminReport _report(Map<String, dynamic> json) => AdminReport(
    id: json['id'] as String,
    uid: json['uid'] as String,
    category: json['category'] as String,
    sectorId: json['sectorId'] as String,
    description: json['description'] as String?,
    status: json['status'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
    photoUrl: _photo(json['photoUrl']),
  );

  /// Solo una URL https de Cloudinary: la API ya la valida al crear el reporte.
  static Uri? _photo(Object? value) {
    final uri = value is String ? Uri.tryParse(value) : null;
    return uri != null &&
            uri.scheme == 'https' &&
            uri.host == 'res.cloudinary.com'
        ? uri
        : null;
  }

  static AdminUser _user(Map<String, dynamic> json) {
    final createdAt = json['createdAt'] as String?;
    return AdminUser(
      uid: json['uid'] as String,
      alias: json['alias'] as String,
      role: json['role'] as String,
      provider: json['provider'] as String,
      createdAt: createdAt == null ? null : DateTime.parse(createdAt).toLocal(),
    );
  }

  static AdminQuestion _question(Map<String, dynamic> json) => AdminQuestion(
    id: json['id'] as String,
    text: json['text'] as String,
    options: (json['options'] as List).cast<String>(),
    correctIndex: (json['correctIndex'] as num).toInt(),
    feedbackCorrect: json['feedbackCorrect'] as String?,
    feedbackWrong: json['feedbackWrong'] as String?,
  );

  static AdminActivity _activity(Map<String, dynamic> json) => AdminActivity(
    gameId: json['gameId'] as String,
    activityId: json['activityId'] as String,
    type: json['type'] as String,
    title: json['title'] as String,
    enabled: json['enabled'] as bool,
  );
}
