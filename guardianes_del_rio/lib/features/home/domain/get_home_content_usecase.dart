import '../../../core/domain/entities/river.dart';
import '../../../core/domain/entities/sector.dart';
import '../../../core/domain/repositories/river_repository.dart';
import '../../../core/error/failure.dart';

/// Lo que Inicio muestra sobre los ríos.
final class HomeContent {
  HomeContent({
    required List<River> rivers,
    required List<Sector> sectors,
    required this.featuredRiver,
    required this.featuredSectorCount,
    required this.featuredSpeciesCount,
  }) : rivers = List.unmodifiable(rivers),
       sectors = List.unmodifiable(sectors);

  final List<River> rivers;
  final List<Sector> sectors;
  final River featuredRiver;
  final int featuredSectorCount;
  final int featuredSpeciesCount;
}

/// Reúne el contenido de Inicio. El río destacado cambia cada día.
final class GetHomeContentUseCase {
  GetHomeContentUseCase(this._rivers, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final RiverRepository _rivers;
  final DateTime Function() _clock;

  Future<HomeContent> call() async {
    final rivers = await _rivers.getRivers();
    if (rivers.isEmpty) throw const NotFoundFailure('No hay ríos cargados');
    final sectors = await _rivers.getSectors();
    final now = _clock();
    final dayOfYear = now.difference(DateTime(now.year)).inDays;
    final featured = rivers[dayOfYear % rivers.length];
    final riverSectors = [
      for (final sector in sectors)
        if (sector.riverIds.contains(featured.id)) sector,
    ];
    return HomeContent(
      rivers: rivers,
      sectors: sectors,
      featuredRiver: featured,
      featuredSectorCount: riverSectors.length,
      featuredSpeciesCount: countDistinctSpecies(riverSectors),
    );
  }
}
