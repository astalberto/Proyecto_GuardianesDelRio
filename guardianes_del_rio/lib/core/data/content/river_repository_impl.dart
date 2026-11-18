import '../../domain/entities/river.dart';
import '../../domain/entities/sector.dart';
import '../../domain/entities/zone.dart';
import '../../domain/repositories/river_repository.dart';
import '../../error/failure.dart';
import 'content_assets.dart';
import 'content_mappers.dart';

/// Catálogo leído del contenido empaquetado (ADR-0015). Cuando exista la
/// sesión (F0.3), un DataSource de Firestore puede reemplazar a [ContentAssets]
/// sin cambiar el contrato.
final class RiverRepositoryImpl implements RiverRepository {
  RiverRepositoryImpl(this._assets);

  final ContentAssets _assets;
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
    final sectors = [
      for (final sector in sectorsDoc) sectorFromJson(sector as Json),
    ]..sort(_byRoute);
    return _Catalog(rivers, sectors);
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
