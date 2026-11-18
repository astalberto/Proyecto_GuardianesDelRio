/// Zona de la ciudad según el periódico del taller (Sur · Centro · Norte).
///
/// Vive en `core/` porque la usan varias features: los sectores (rivers, Cody)
/// y los juegos por zona (games, Josué), y una feature no puede importar a
/// otra (regla 4).
///
/// [id] es el valor guardado en Firestore (`zones/{id}`, `zoneId` de sectores
/// y juegos en `firebase/seeds/`).
enum Zone {
  south('sur', 'Zona Sur'),
  center('centro', 'Zona Centro'),
  north('norte', 'Zona Norte');

  const Zone(this.id, this.label);

  final String id;

  /// Nombre para mostrar en la UI.
  final String label;

  /// Convierte el `zoneId` de Firestore. Lanza [ArgumentError] si no existe.
  static Zone fromId(String id) => values.firstWhere(
    (zone) => zone.id == id,
    orElse: () => throw ArgumentError.value(id, 'id', 'Zona desconocida'),
  );
}
