/// Lo que ve y maneja el perfil de administración (ADR-0029). Solo existe en el
/// modo servidor: todo sale de las rutas `/admin` de la API.
library;

/// Un reporte con todos sus campos, también quién lo hizo (`uid`).
final class AdminReport {
  const AdminReport({
    required this.id,
    required this.uid,
    required this.category,
    required this.sectorId,
    required this.status,
    required this.createdAt,
    this.description,
    this.photoUrl,
  });

  final String id;
  final String uid;

  /// La foto en Cloudinary (ADR-0023). Solo la ve la moderación: nunca se
  /// publica.
  final Uri? photoUrl;

  /// `trash`, `sewage`, `debris`, `smell`, `flood` o `landslide`.
  final String category;
  final String sectorId;
  final String? description;

  /// `received`, `in_review`, `approved`, `resolved` o `rejected`.
  final String status;
  final DateTime createdAt;
}

/// Una cuenta: alias, rol y cómo entra. Nunca el correo (regla 7).
final class AdminUser {
  const AdminUser({
    required this.uid,
    required this.alias,
    required this.role,
    required this.provider,
    this.createdAt,
  });

  final String uid;
  final String alias;
  final String role;

  /// `password` o `google.com`.
  final String provider;
  final DateTime? createdAt;

  bool get isAdmin => role == 'admin';
}

/// Una pregunta de quiz, con la respuesta correcta.
final class AdminQuestion {
  const AdminQuestion({
    required this.id,
    required this.text,
    required this.options,
    required this.correctIndex,
    this.feedbackCorrect,
    this.feedbackWrong,
  });

  final String id;
  final String text;
  final List<String> options;
  final int correctIndex;
  final String? feedbackCorrect;
  final String? feedbackWrong;
}

/// El quiz de una lección.
final class AdminQuiz {
  const AdminQuiz({
    required this.lessonId,
    required this.title,
    required this.questions,
  });

  final String lessonId;
  final String title;
  final List<AdminQuestion> questions;
}

/// Lo que cambia el admin en una pregunta.
final class QuestionEdit {
  const QuestionEdit({
    required this.text,
    required this.options,
    required this.correctIndex,
    this.feedbackCorrect,
    this.feedbackWrong,
  });

  final String text;
  final List<String> options;
  final int correctIndex;
  final String? feedbackCorrect;
  final String? feedbackWrong;
}

/// Una actividad de juego (lo que el usuario ve como "un juego").
final class AdminActivity {
  const AdminActivity({
    required this.gameId,
    required this.activityId,
    required this.type,
    required this.title,
    required this.enabled,
  });

  final String gameId;
  final String activityId;
  final String type;
  final String title;
  final bool enabled;

  AdminActivity withEnabled(bool value) => AdminActivity(
    gameId: gameId,
    activityId: activityId,
    type: type,
    title: title,
    enabled: value,
  );
}
