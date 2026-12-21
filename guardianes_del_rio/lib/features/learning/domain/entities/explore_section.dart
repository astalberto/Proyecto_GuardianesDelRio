import '../../../../core/domain/entities/zone.dart';
import 'lesson.dart';

/// Una lección en Explora, con el nombre corto del sector del que habla.
final class ExploreLesson {
  const ExploreLesson(this.lesson, {this.sectorName});

  final LessonSummary lesson;

  /// `null` si la lección no es de un sector.
  final String? sectorName;
}

/// Las lecciones de una zona de la ciudad, en su orden. Sin [zone], las que
/// no son de un sector, como la de inundaciones.
final class ExploreSection {
  ExploreSection({required this.zone, required List<ExploreLesson> lessons})
    : lessons = List.unmodifiable(lessons);

  final Zone? zone;
  final List<ExploreLesson> lessons;
}

/// Cuántas lecciones hay en todas las secciones.
int lessonCount(List<ExploreSection> sections) =>
    sections.fold(0, (sum, section) => sum + section.lessons.length);
