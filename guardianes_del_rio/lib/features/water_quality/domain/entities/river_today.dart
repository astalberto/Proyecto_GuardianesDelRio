import '../../../../core/domain/entities/river.dart';
import 'river_flow_overview.dart';

/// Cómo está un río hoy, para la tarjeta "Los ríos hoy" de Inicio
/// (ADR-0041): su caudal estimado y qué tan peligroso está.
final class RiverToday {
  const RiverToday({required this.river, this.overview});

  final River river;

  /// El tramo que más preocupa y su nivel; `null` si el río no tiene
  /// pronóstico ahora.
  final RiverFlowOverview? overview;
}
