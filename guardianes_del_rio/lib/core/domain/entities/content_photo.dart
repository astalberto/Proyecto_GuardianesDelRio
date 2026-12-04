/// Foto del contenido editorial, empaquetada en la app y con su crédito
/// (ADR-0033). Solo entran licencias que permiten cualquier uso dando
/// crédito (CC0, CC BY, CC BY-SA); lo comprueba el exportador del contenido.
final class ContentPhoto {
  const ContentPhoto({
    required this.asset,
    required this.alt,
    required this.author,
    required this.license,
    required this.licenseUrl,
    required this.sourceUrl,
    this.changes,
  });

  /// Ruta del asset dentro de la app (`assets/images/img_rio_<id>_<n>.webp`).
  final String asset;

  /// Texto alternativo: lo que muestra la foto, para el lector de pantalla.
  final String alt;
  final String author;

  /// Nombre corto de la licencia, por ejemplo "CC BY-SA 4.0".
  final String license;
  final String licenseUrl;

  /// Página original de la foto (Wikimedia Commons, Flickr…).
  final String sourceUrl;

  /// Cambios hechos además de reducirla, por ejemplo "Recortada".
  final String? changes;

  /// Crédito corto que va debajo de la foto.
  String get credit => 'Foto: $author · $license';
}
