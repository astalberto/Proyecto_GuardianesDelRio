import '../../../core/domain/entities/flood_alert.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/domain/entities/river_flow.dart';

// Lo que dice la app del caudal estimado (ADR-0039). El gráfico ayuda, pero
// todo lo importante está escrito (estándar §7.3 y §12).

const _weekdays = [
  'lunes',
  'martes',
  'miércoles',
  'jueves',
  'viernes',
  'sábado',
  'domingo',
];

/// El tramo en una palabra, para elegirlo: "río Malacatos (centro)" es
/// "Centro". Sin paréntesis, el nombre entero.
String reachPlace(String label) => capitalized(
  RegExp(r'\(([^)]+)\)').firstMatch(label)?.group(1)?.trim() ?? label,
);

/// El día, contado desde [now]: "ayer", "hoy", "mañana" o "lunes 14".
String dayName(DateTime date, DateTime now) =>
    switch (_daysBetween(now, date)) {
      -1 => 'ayer',
      0 => 'hoy',
      1 => 'mañana',
      _ => '${_weekdays[date.weekday - 1]} ${date.day}',
    };

/// Cuándo, dentro de una frase: "hoy a las 19:00" o "el lunes 14 a las 13:00".
String momentText(DateTime date, DateTime now) =>
    '${_onDay(date, now)} a las ${formatHour(date)}';

/// El día dentro de una frase: "hoy", "el lunes 14" o, si queda a una semana o
/// más, "el 3 de diciembre de 2026".
String _onDay(DateTime date, DateTime now) =>
    switch (_daysBetween(now, date).abs()) {
      < 2 => dayName(date, now),
      < 7 => 'el ${dayName(date, now)}',
      _ => 'el ${formatLongDate(date)}',
    };

/// Días de calendario entre dos fechas, sin contar las horas.
int _daysBetween(DateTime from, DateTime to) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

/// Cuándo llega el máximo previsto; "ahora" si es el caudal actual.
String peakMomentText(ReachFlow flow) =>
    _peaksNow(flow) ? 'ahora' : momentText(flow.peak.at.toLocal(), flow.now);

bool _peaksNow(ReachFlow flow) => identical(flow.peak, flow.current);

/// El nivel que va en el gráfico: el que alcanza el máximo previsto o, si no
/// llega a ninguno, el de vigilancia.
({String name, double flow}) flowThreshold(ReachFlow flow) =>
    flow.level == FloodLevel.warning
    ? (name: 'Alerta', flow: flow.reach.warningFlow)
    : (name: 'Vigilancia', flow: flow.reach.watchFlow);

/// Qué significa el caudal, en dos frases (E-12): cuánta agua es y si sube o
/// baja, o qué nivel pasa y qué hacer. Lo demás de qué hacer lo dicen las
/// alertas, una sola vez.
String flowSummary(ReachFlow flow) {
  final passes = _peaksNow(flow)
      ? 'El caudal estimado ya pasa'
      : 'El máximo previsto, ${peakMomentText(flow)}, pasa';
  return switch (flow.level) {
    FloodLevel.warning =>
      '$passes el nivel de alerta: puede haber una crecida fuerte. No te '
          'acerques a la orilla ni cruces el río.',
    FloodLevel.watch =>
      '$passes el nivel de vigilancia: puede haber una crecida. Mantente '
          'lejos de la orilla.',
    null => '${_litersText(flow.current.flow)} ${_trendText(flow)}',
  };
}

String _trendText(ReachFlow flow) {
  final end = _onDay(flow.points.last.at.toLocal(), flow.now);
  return switch (flow.trend) {
    FlowTrend.rising =>
      'Se espera que suba hasta ${formatFlow(flow.peak.flow)} m³/s '
          '${peakMomentText(flow)}, sin llegar al nivel de vigilancia.',
    FlowTrend.falling => 'Se espera que vaya bajando hasta $end.',
    // "No muestra una crecida hasta el martes" se leería como que el martes sí.
    FlowTrend.steady =>
      'El pronóstico llega hasta $end y no muestra una crecida.',
  };
}

/// 1 m³ son 1000 litros, redondeados para leerlos de un vistazo. Van sin punto
/// de miles: junto a "7.1 m³/s", "7.100 litros" parecería el mismo número.
String _litersText(double flow) {
  final liters = flow * 1000;
  final step = liters < 100 ? 10 : 100;
  final rounded = (liters / step).round() * step;
  if (rounded == 0) return 'Según el modelo, casi no pasa agua.';
  final amount = rounded < 10000
      ? '$rounded'
      : '${(liters / 1000).round()} mil';
  return 'Cada segundo pasan unos $amount litros de agua.';
}

/// El gráfico dicho en una frase, para el lector de pantalla.
String flowChartLabel(ReachFlow flow) {
  final threshold = flowThreshold(flow);
  return 'Gráfico del caudal estimado hasta '
      '${momentText(flow.points.last.at.toLocal(), flow.now)}, en metros '
      'cúbicos por segundo: ${formatFlow(flow.current.flow)} ahora y un máximo '
      'de ${formatFlow(flow.peak.flow)}, ${peakMomentText(flow)}. El nivel de '
      '${threshold.name.toLowerCase()} es ${formatFlow(threshold.flow)}.';
}

/// "0.9 a 1.2 m³/s", o un solo valor si el día no cambia.
String dayFlowText(DayFlow day) {
  final (min, max) = (formatFlow(day.min), formatFlow(day.max));
  return min == max ? '$max m³/s' : '$min a $max m³/s';
}
