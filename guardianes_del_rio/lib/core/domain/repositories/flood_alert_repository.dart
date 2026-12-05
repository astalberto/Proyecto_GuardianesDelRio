import '../entities/flood_alert.dart';

/// Alertas de crecida recientes (`alerts/` en Firestore, ADR-0031 y
/// ADR-0032). Vive en `core/` porque las leen Eco-Datos, Inicio y el mapa.
abstract interface class FloodAlertRepository {
  /// Las creadas desde [since], en vivo. Lanza un `Failure` si no se pueden leer.
  Stream<List<FloodAlert>> watchSince(DateTime since);
}
