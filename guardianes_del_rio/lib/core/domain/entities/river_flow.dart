import 'flood_alert.dart';

/// Caudal estimado en un momento, en m³/s.
final class FlowPoint {
  const FlowPoint(this.at, this.flow);

  final DateTime at;
  final double flow;
}

/// Pronóstico de caudal de un tramo de río, tal como llega de su fuente
/// (ADR-0039). Lo calcula un modelo con el pronóstico del clima (GEOGLOWS): no
/// es la medición de un sensor, y la app lo dice siempre.
final class ReachForecast {
  const ReachForecast({
    required this.id,
    required this.riverId,
    required this.label,
    required this.sectorIds,
    required this.points,
    required this.watchFlow,
    required this.warningFlow,
    required this.updatedAt,
  });

  /// El tramo: "malacatos-centro".
  final String id;
  final String riverId;

  /// Su nombre: "río Malacatos (centro)".
  final String label;
  final List<String> sectorIds;

  /// Cada 3 horas, en orden.
  final List<FlowPoint> points;

  /// El caudal de una crecida de cada 2 y de cada 5 años: los umbrales de
  /// «Vigilancia» y «Alerta», los mismos que crean las alertas (ADR-0031).
  final double watchFlow;
  final double warningFlow;

  /// Cuándo se consultó el pronóstico.
  final DateTime updatedAt;
}

/// Hacia dónde va el caudal en los próximos 3 días.
enum FlowTrend { rising, steady, falling }

/// El menor y el mayor caudal estimado de un día.
final class DayFlow {
  const DayFlow({required this.day, required this.min, required this.max});

  final DateTime day;
  final double min;
  final double max;
}

/// El caudal de un tramo, de ahora a 3 días, listo para mostrar.
final class ReachFlow {
  const ReachFlow({
    required this.reach,
    required this.sectorNames,
    required this.points,
    required this.now,
  }) : assert(points.length > 1);

  /// Hasta dónde mira, igual que las alertas del backend (ADR-0031).
  static const horizon = Duration(hours: 72);

  /// El caudal de [forecast] desde el último punto que ya pasó hasta
  /// [horizon]. `null` si quedan menos de dos puntos: un pronóstico que ya se
  /// acabó sería un dato del pasado con cara de actual.
  static ReachFlow? ahead(
    ReachForecast forecast,
    DateTime now, {
    List<String> sectorNames = const [],
  }) {
    final points = forecast.points;
    final last = points.lastIndexWhere((point) => !point.at.isAfter(now));
    final end = now.add(horizon);
    final ahead = [
      ...points.skip(last < 0 ? 0 : last).takeWhile((p) => !p.at.isAfter(end)),
    ];
    if (ahead.length < 2) return null;
    return ReachFlow(
      reach: forecast,
      sectorNames: sectorNames,
      points: ahead,
      now: now,
    );
  }

  /// Pasado este tiempo sin consultarse, el pronóstico ya no es de fiar: la
  /// vigilancia corre cada 3 horas, así que son 4 pasadas perdidas.
  static const staleAfter = Duration(hours: 12);

  /// Un cambio menor que esta parte del nivel de vigilancia no se anuncia. El
  /// caudal sube y baja un poco cada día con la lluvia de la tarde, y decir
  /// "sube" por eso alarmaría sin motivo.
  static const noticeableShare = 0.05;

  final ReachForecast reach;
  final List<String> sectorNames;

  /// Desde el último punto que ya pasó. Siempre hay al menos dos.
  final List<FlowPoint> points;

  /// La hora con la que se calculó: "hoy" y "mañana" se cuentan desde aquí.
  final DateTime now;

  FlowPoint get current => points.first;

  /// El máximo previsto; si se repite, el primero.
  FlowPoint get peak => points.reduce((a, b) => b.flow > a.flow ? b : a);

  /// El umbral que alcanza el máximo previsto, con la misma regla que las
  /// alertas; `null` si no llega a ninguno.
  FloodLevel? get level => switch (peak.flow) {
    final flow when flow >= reach.warningFlow => FloodLevel.warning,
    final flow when flow >= reach.watchFlow => FloodLevel.watch,
    _ => null,
  };

  FlowTrend get trend {
    final noticeable = reach.watchFlow * noticeableShare;
    if (peak.flow - current.flow >= noticeable) return FlowTrend.rising;
    if (current.flow - points.last.flow >= noticeable) return FlowTrend.falling;
    return FlowTrend.steady;
  }

  bool get isStale => now.difference(reach.updatedAt) > staleAfter;

  /// El mínimo y el máximo de cada día, en la hora del teléfono.
  List<DayFlow> get days {
    final byDay = <DateTime, List<double>>{};
    for (final point in points) {
      final local = point.at.toLocal();
      byDay
          .putIfAbsent(DateTime(local.year, local.month, local.day), () => [])
          .add(point.flow);
    }
    return [
      for (final MapEntry(key: day, value: flows) in byDay.entries)
        DayFlow(
          day: day,
          min: flows.reduce((a, b) => a < b ? a : b),
          max: flows.reduce((a, b) => a > b ? a : b),
        ),
    ];
  }
}
