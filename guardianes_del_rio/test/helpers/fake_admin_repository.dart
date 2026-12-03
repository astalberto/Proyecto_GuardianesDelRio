import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/features/admin/domain/entities/admin_entities.dart';
import 'package:guardianes_del_rio/features/admin/domain/repositories/admin_repository.dart';

/// Administración en memoria, como la dejaría la API (ADR-0029). [failure]
/// hace fallar cualquier cambio (borrar, editar, habilitar).
final class FakeAdminRepository implements AdminRepository {
  FakeAdminRepository({this.failure});

  Failure? failure;

  final List<AdminReport> reportList = [
    AdminReport(
      id: 'cuenta-2_r1',
      uid: 'cuenta-2',
      category: 'flood',
      sectorId: 'B2',
      status: 'approved',
      createdAt: DateTime(2026, 11, 22, 10),
      description: 'El agua subió hasta la vereda',
    ),
    AdminReport(
      id: 'cuenta-1_r1',
      uid: 'cuenta-1',
      category: 'trash',
      sectorId: 'A1',
      status: 'received',
      createdAt: DateTime(2026, 11, 20, 9),
    ),
  ];

  final List<AdminUser> userList = [
    AdminUser(
      uid: 'cuenta-2',
      alias: 'Río Claro',
      role: 'user',
      provider: 'google.com',
      createdAt: DateTime(2026, 11, 21),
    ),
    const AdminUser(
      uid: 'cuenta-1',
      alias: 'Nube',
      role: 'admin',
      provider: 'password',
    ),
  ];

  final List<AdminQuiz> quizList = [
    const AdminQuiz(
      lessonId: 'leccion-malacatos-1',
      title: 'El río Malacatos',
      questions: [
        AdminQuestion(
          id: 'q1',
          text: '¿Qué río pasa por La Tebaida?',
          options: ['Zamora', 'Malacatos', 'Jipiro'],
          correctIndex: 1,
          feedbackCorrect: '¡Muy bien!',
        ),
      ],
    ),
  ];

  final List<AdminActivity> activityList = [
    const AdminActivity(
      gameId: 'A5',
      activityId: 'A5-wordsearch',
      type: 'word_search',
      title: 'Sopa de letras',
      enabled: true,
    ),
    const AdminActivity(
      gameId: 'A5',
      activityId: 'A5-maze',
      type: 'maze',
      title: 'Laberinto',
      enabled: false,
    ),
  ];

  final List<String> deletedReports = [];
  final List<String> deletedUsers = [];
  final List<(String, String)> moderations = [];
  QuestionEdit? lastEdit;

  void _maybeFail() {
    if (failure case final failure?) throw failure;
  }

  @override
  Future<List<AdminReport>> reports({String? status}) async => [
    for (final report in reportList)
      if (status == null || report.status == status) report,
  ];

  @override
  Future<void> deleteReport(String reportId) async {
    _maybeFail();
    deletedReports.add(reportId);
    reportList.removeWhere((report) => report.id == reportId);
  }

  @override
  Future<AdminReport> moderateReport(String reportId, String status) async {
    _maybeFail();
    final index = reportList.indexWhere((report) => report.id == reportId);
    if (index < 0) throw const NotFoundFailure('report_not_found');
    moderations.add((reportId, status));
    final before = reportList[index];
    return reportList[index] = AdminReport(
      id: before.id,
      uid: before.uid,
      category: before.category,
      sectorId: before.sectorId,
      status: status,
      createdAt: before.createdAt,
      description: before.description,
    );
  }

  @override
  Future<List<AdminUser>> users() async => [...userList];

  @override
  Future<void> deleteUser(String uid) async {
    _maybeFail();
    deletedUsers.add(uid);
    userList.removeWhere((user) => user.uid == uid);
  }

  @override
  Future<List<AdminQuiz>> quizzes() async => [...quizList];

  @override
  Future<AdminQuestion> updateQuestion(
    String lessonId,
    String questionId,
    QuestionEdit edit,
  ) async {
    _maybeFail();
    lastEdit = edit;
    return AdminQuestion(
      id: questionId,
      text: edit.text,
      options: edit.options,
      correctIndex: edit.correctIndex,
      feedbackCorrect: edit.feedbackCorrect,
      feedbackWrong: edit.feedbackWrong,
    );
  }

  @override
  Future<List<AdminActivity>> activities() async => [...activityList];

  @override
  Future<AdminActivity> setActivityEnabled(
    String activityId,
    bool enabled,
  ) async {
    _maybeFail();
    final index = activityList.indexWhere((a) => a.activityId == activityId);
    if (index < 0) throw const NotFoundFailure('activity_not_found');
    return activityList[index] = activityList[index].withEnabled(enabled);
  }
}
