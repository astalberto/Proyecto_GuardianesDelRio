import '../../domain/entities/river.dart';
import '../../domain/entities/sector.dart';
import '../../domain/entities/zone.dart';
import '../../domain/repositories/river_repository.dart';
import '../../error/failure.dart';
import 'content_source.dart';
import 'content_mappers.dart';

/// Catálogo de ríos y sectores. [ContentSource] decide de dónde sale: lo
/// empaquetado (ADR-0015) o Firestore con respaldo (ADR-0021).
final class RiverRepositoryImpl implements RiverRepository {
  RiverRepositoryImpl(this._assets);

  final ContentSource _assets;
  Future<_Catalog>? _catalog;

  Future<_Catalog> _load() => _catalog ??= _read().catchError((Object error) {
    // Un fallo no se recuerda: "Intentar otra vez" vuelve a leer.
    _catalog = null;
    throw error is Failure ? error : const ServerFailure();
  });

  Future<_Catalog> _read() async {
    final riversDoc = await _assets.load('rivers') as Json;
    final sectorsDoc = await _assets.load('sectors') as List;
    final rivers = [
      for (final river in riversDoc['rivers'] as List)
        riverFromJson(river as Json),
    ]..sort((a, b) => a.order.compareTo(b.order));
    final lessons = await _lessonsBySector();
    final sectors = [
      for (final sector in sectorsDoc.cast<Json>())
        sectorFromJson(sector, lessonId: lessons[sector['id']]),
    ]..sort(_byRoute);
    return _Catalog(rivers, sectors);
  }

  /// La lección de cada sector (la de menor `order` si hubiera varias), para
  /// enlazarla desde su ficha. Es un extra: si las lecciones no se pueden
  /// leer, el catálogo sale igual, sin el enlace.
  Future<Map<String, String>> _lessonsBySector() async {
    try {
      final lessons = [
        for (final lesson
            in (await _assets.load('lessons') as List).cast<Json>())
          if (lesson case {
            'id': final String id,
            'sectorId': final String sectorId,
          })
            (id: id, sectorId: sectorId, order: lesson['order'] as num? ?? 0),
      ]..sort((a, b) => a.order.compareTo(b.order));
      final bySector = <String, String>{};
      for (final lesson in lessons) {
        bySector.putIfAbsent(lesson.sectorId, () => lesson.id);
      }
      return bySector;
    } on Object {
      return const {};
    }
  }

  static int _byRoute(Sector a, Sector b) {
    final zone = a.zone.index.compareTo(b.zone.index);
    return zone != 0 ? zone : a.order.compareTo(b.order);
  }

  @override
  Future<List<River>> getRivers() async => (await _load()).rivers;

  @override
  Future<River> getRiver(String riverId) async {
    for (final river in (await _load()).rivers) {
      if (river.id == riverId) return river;
    }
    throw NotFoundFailure('No existe el río "$riverId"');
  }

  @override
  Future<List<Sector>> getSectors({String? riverId, Zone? zone}) async => [
    for (final sector in (await _load()).sectors)
      if ((riverId == null || sector.riverIds.contains(riverId)) &&
          (zone == null || sector.zone == zone))
        sector,
  ];

  @override
  Future<Sector> getSector(String sectorId) async {
    for (final sector in (await _load()).sectors) {
      if (sector.id == sectorId) return sector;
    }
    throw NotFoundFailure('No existe el sector "$sectorId"');
  }
}

final class _Catalog {
  _Catalog(List<River> rivers, List<Sector> sectors)
    : rivers = List.unmodifiable(rivers),
      sectors = List.unmodifiable(sectors);

  final List<River> rivers;
  final List<Sector> sectors;
}
