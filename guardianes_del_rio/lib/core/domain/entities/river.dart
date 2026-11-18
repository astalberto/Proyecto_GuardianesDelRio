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
  }) : course = List.unmodifiable(course.map(List<GeoPoint>.unmodifiable));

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
}
