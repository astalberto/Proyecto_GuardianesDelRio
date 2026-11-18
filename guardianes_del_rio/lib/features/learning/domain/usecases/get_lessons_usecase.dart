import '../entities/lesson.dart';
import '../repositories/lesson_repository.dart';

/// Lecciones publicadas en orden; si se da [riverId], solo las de ese río.
final class GetLessonsUseCase {
  const GetLessonsUseCase(this._repository);

  final LessonRepository _repository;

  Future<List<LessonSummary>> call({String? riverId}) =>
      _repository.getLessons(riverId: riverId);
}
