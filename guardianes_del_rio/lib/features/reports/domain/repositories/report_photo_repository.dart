/// De dónde sale la foto del reporte.
enum PhotoSource { camera, gallery }

/// La foto de un reporte en el teléfono (ADR-0023). Se copia al
/// almacenamiento de la app para que sobreviva hasta que el reporte se envíe.
abstract interface class ReportPhotoRepository {
  /// `false` donde no se pueden tomar fotos (la web de desarrollo): ahí el
  /// reporte se envía sin foto.
  bool get isAvailable;

  /// La ruta de la copia, o `null` si la persona cerró la cámara o la galería.
  Future<String?> pick(PhotoSource source);

  /// Borra la copia; si ya no estaba, no hace nada.
  Future<void> discard(String path);
}
