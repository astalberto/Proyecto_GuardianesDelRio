import 'content_photo.dart';

/// Coordenada geográfica en grados.
final class GeoPoint {
  const GeoPoint({required this.lat, required this.lng});

  final double lat;
  final double lng;
}

/// Ficha de un río (DATA_MODEL.md, River). Vive en `core/` porque la usan el
/// mapa, las fichas, Inicio y los reportes (regla 4).
final class River {
  River({
    required this.id,
    required this.order,
    required this.name,
    required this.shortName,
    required this.summary,
    required this.funFact,
    required this.careTip,
    required this.moreInfo,
    required List<List<GeoPoint>> course,
    this.lessonId,
    this.highPriority = false,
    this.ecoHighPriority = false,
    List<ContentPhoto> photos = const [],
  }) : course = List.unmodifiable(course.map(List<GeoPoint>.unmodifiable)),
       photos = List.unmodifiable(photos);

  /// Slug: `malacatos`, `zamora`, `jipiro`.
  final String id;
  final int order;
  final String name;
  final String shortName;

  /// Nivel 1 de lectura (plan §2.2): frases cortas para niños.
  final String summary;
  final String funFact;

  /// Qué puedes hacer tú para cuidarlo.
  final String careTip;

  /// Nivel 2 de lectura ("Saber más"), con datos del periódico.
  final String moreInfo;

  /// Trazado real: una o más líneas de puntos.
  final List<List<GeoPoint>> course;

  /// Lección relacionada, si existe.
  final String? lessonId;

  /// Su ficha da Gotas XP la primera vez que se consulta (`priority: high`,
  /// ADR-0027).
  final bool highPriority;

  /// Su Eco-Datos da Gotas XP la primera vez que se consulta
  /// (`ecoPriority: high`, ADR-0027).
  final bool ecoHighPriority;

  /// Fotos del río con licencia libre, en orden: la primera es la portada.
  /// Puede no tener ninguna (ADR-0033).
  final List<ContentPhoto> photos;

  /// `refId` del Eco-Datos de este río en `content_viewed`; el exportador del
  /// contenido usa el mismo (`eco_content_id`).
  String get ecoContentId => 'eco-$id';
}
