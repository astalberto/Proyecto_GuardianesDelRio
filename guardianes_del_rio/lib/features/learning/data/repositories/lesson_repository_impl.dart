import '../../../../core/data/content/content_mappers.dart';
import '../../../../core/data/content/content_source.dart';
import '../../../../core/error/failure.dart';
import '../../domain/entities/lesson.dart';
import '../../domain/entities/question.dart';
import '../../domain/repositories/lesson_repository.dart';
import '../lesson_mappers.dart';

/// Lecciones generadas desde `firebase/seeds/lessons/` (ADR-0019).
/// [ContentSource] decide si salen de lo empaquetado o de Firestore
/// (ADR-0021).
final class LessonRepositoryImpl implements LessonRepository {
  LessonRepositoryImpl(this._content);

  final ContentSource _content;
  Future<Map<String, _LessonContent>>? _lessons;

  Future<Map<String, _LessonContent>> _load() =>
      _lessons ??= _read().catchError((Object error) {
        // Un fallo no se recuerda: "Intentar otra vez" vuelve a leer.
        _lessons = null;
        throw error is Failure ? error : const ServerFailure();
      });

  Future<Map<String, _LessonContent>> _read() async => {
    for (final json in await _content.load('lessons') as List)
      (json as Json)['id'] as String: (
        lesson: lessonFromJson(json),
        questions: questionsFromJson(json),
      ),
  };

  Future<_LessonContent> _lessonOrThrow(String lessonId) async =>
      (await _load())[lessonId] ??
      (throw NotFoundFailure('No existe la lección "$lessonId"'));

  @override
  Future<List<LessonSummary>> getLessons({String? riverId}) async {
    final lessons = await _load();
    return [
      for (final content in lessons.values)
        if (riverId == null || content.lesson.riverId == riverId)
          content.lesson.summary,
    ]..sort((a, b) => a.order.compareTo(b.order));
  }

  @override
  Future<Lesson> getLesson(String lessonId) async =>
      (await _lessonOrThrow(lessonId)).lesson;

  @override
  Future<List<Question>> getQuestions(String lessonId) async {
    final content = await _lessonOrThrow(lessonId);
    return [
      for (final id in content.lesson.questionIds)
        content.questions[id] ??
            (throw NotFoundFailure('La lección "$lessonId" no tiene "$id"')),
    ];
  }
}

typedef _LessonContent = ({Lesson lesson, Map<String, Question> questions});
