import '../../../../core/domain/entities/zone.dart';
import '../../../../core/domain/repositories/river_repository.dart';
import '../entities/explore_section.dart';
import '../repositories/lesson_repository.dart';

/// Las lecciones de Explora por zona, en el recorrido del agua (Sur → Centro
/// → Norte), y al final las que no son de un sector. Una lección cuyo sector
/// no está en el catálogo va con estas últimas, sin nombre de sector.
final class GetExploreSectionsUseCase {
  const GetExploreSectionsUseCase(this._lessons, this._rivers);

  final LessonRepository _lessons;
  final RiverRepository _rivers;

  Future<List<ExploreSection>> call() async {
    final lessons = await _lessons.getLessons();
    final sectors = {
      for (final sector in await _rivers.getSectors()) sector.id: sector,
    };
    final byZone = <Zone?, List<ExploreLesson>>{};
    for (final lesson in lessons) {
      final sector = sectors[lesson.sectorId];
      (byZone[sector?.zone] ??= []).add(
        ExploreLesson(lesson, sectorName: sector?.shortName),
      );
    }
    return [
      for (final zone in <Zone?>[...Zone.values, null])
        if (byZone[zone] case final lessons?)
          ExploreSection(zone: zone, lessons: lessons),
    ];
  }
}
