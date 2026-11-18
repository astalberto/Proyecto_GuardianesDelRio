import 'package:flutter/material.dart';

import '../../domain/entities/river.dart';
import '../../domain/entities/sector.dart';
import '../../theme/app_colors.dart';

/// Color de cada río en mapas y leyendas (estándar §7.3).
Color riverColor(String riverId) => switch (riverId) {
  'malacatos' => AppColors.riverMalacatos,
  'zamora' => AppColors.riverZamora,
  _ => AppColors.riverJipiro,
};

/// Rectángulo geográfico.
final class GeoBounds {
  const GeoBounds({
    required this.south,
    required this.west,
    required this.north,
    required this.east,
  });

  factory GeoBounds.around(Iterable<GeoPoint> points) {
    var south = 90.0, north = -90.0, west = 180.0, east = -180.0;
    for (final point in points) {
      if (point.lat < south) south = point.lat;
      if (point.lat > north) north = point.lat;
      if (point.lng < west) west = point.lng;
      if (point.lng > east) east = point.lng;
    }
    return GeoBounds(south: south, west: west, north: north, east: east);
  }

  /// Zona que puede recorrer el mapa: los ríos de Loja y su entorno.
  static const loja = GeoBounds(
    south: -4.095,
    west: -79.275,
    north: -3.885,
    east: -79.15,
  );

  /// Centro de la ciudad, donde se unen los ríos.
  static const cityCore = GeoBounds(
    south: -4.022,
    west: -79.236,
    north: -3.966,
    east: -79.176,
  );

  final double south;
  final double west;
  final double north;
  final double east;

  GeoPoint get center =>
      GeoPoint(lat: (south + north) / 2, lng: (west + east) / 2);
}

final class MapRiverLine {
  const MapRiverLine({
    required this.id,
    required this.name,
    required this.color,
    required this.segments,
  });

  final String id;
  final String name;
  final Color color;
  final List<List<GeoPoint>> segments;
}

/// Hito tocable del mapa.
final class MapSpot {
  const MapSpot({required this.id, required this.label, required this.point});

  final String id;
  final String label;
  final GeoPoint point;
}

/// Lo que dibuja cualquier mapa de la app.
final class RiverMapScene {
  const RiverMapScene({required this.rivers, required this.spots});

  factory RiverMapScene.from(List<River> rivers, List<Sector> sectors) =>
      RiverMapScene(
        rivers: [
          for (final river in rivers)
            MapRiverLine(
              id: river.id,
              name: river.name,
              color: riverColor(river.id),
              segments: river.course,
            ),
        ],
        spots: [
          for (final sector in sectors)
            MapSpot(
              id: sector.id,
              label: sector.shortName,
              point: sector.location,
            ),
        ],
      );

  final List<MapRiverLine> rivers;
  final List<MapSpot> spots;
}

/// Órdenes que entiende un mapa (el de Mapbox y el esquemático).
abstract interface class RiverMapCommands {
  void zoomBy(double levels);

  void fitAll();

  void focusSpot(String spotId);

  void focusRiver(String riverId);
}

/// Permite a los botones de la pantalla manejar el mapa sin conocer cuál es.
final class RiverMapController {
  RiverMapCommands? _commands;

  // ignore: use_setters_to_change_properties
  void attach(RiverMapCommands commands) => _commands = commands;

  void detach(RiverMapCommands commands) {
    if (identical(_commands, commands)) _commands = null;
  }

  void zoomIn() => _commands?.zoomBy(1);

  void zoomOut() => _commands?.zoomBy(-1);

  void fitAll() => _commands?.fitAll();

  void focusSpot(String spotId) => _commands?.focusSpot(spotId);

  void focusRiver(String riverId) => _commands?.focusRiver(riverId);
}

/// Configuración común de los mapas.
final class RiverMapProps {
  const RiverMapProps({
    required this.scene,
    this.selectedSpotId,
    this.selectedRiverId,
    this.emphasizedSpotIds,
    this.controller,
    this.onSpotTap,
    this.onRiverTap,
    this.onBackgroundTap,
    this.bottomInset = 0,
  });

  final RiverMapScene scene;
  final String? selectedSpotId;
  final String? selectedRiverId;

  /// Si no es `null`, los demás hitos se atenúan (filtros del mapa).
  final Set<String>? emphasizedSpotIds;
  final RiverMapController? controller;
  final ValueChanged<String>? onSpotTap;
  final ValueChanged<String>? onRiverTap;
  final VoidCallback? onBackgroundTap;

  /// Alto tapado por el panel inferior: el mapa centra por encima de él.
  final double bottomInset;
}

/// Construye el mapa disponible en esta plataforma.
typedef RiverMapBuilder = Widget Function(RiverMapProps props);
