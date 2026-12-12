/// Número con punto como separador de miles (estándar §4.3: `1.240 XP`).
String formatThousands(int value) {
  final digits = value.abs().toString();
  final buffer = StringBuffer(value < 0 ? '-' : '');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

/// Recompensa con signo y unidad (estándar §10; la unidad es "Gotas XP",
/// decisión D9): `+1.240 Gotas XP`.
String formatReward(int points) => '+${formatThousands(points)} Gotas XP';

/// Tiempo restante en el formato del estándar (§10): `04h 22m`.
String formatRemaining(Duration remaining) {
  final safe = remaining.isNegative ? Duration.zero : remaining;
  final hours = safe.inHours.toString().padLeft(2, '0');
  final minutes = (safe.inMinutes % 60).toString().padLeft(2, '0');
  return '${hours}h ${minutes}m';
}

/// Caudal en m³/s con punto decimal (estándar §4.3: `14.2 m³/s`). Un río muy
/// bajo lleva dos decimales, para no decir que no tiene agua.
String formatFlow(double value) =>
    value.toStringAsFixed(value > 0 && value < 0.1 ? 2 : 1);

/// Hora de 24 horas: `07:05`.
String formatHour(DateTime date) =>
    '${date.hour.toString().padLeft(2, '0')}:'
    '${date.minute.toString().padLeft(2, '0')}';

/// La primera letra en mayúscula: `río Jipiro` → `Río Jipiro`.
String capitalized(String text) =>
    text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);

/// Fecha corta en español: `10 de marzo de 2025`.
String formatLongDate(DateTime date) {
  const months = [
    'enero',
    'febrero',
    'marzo',
    'abril',
    'mayo',
    'junio',
    'julio',
    'agosto',
    'septiembre',
    'octubre',
    'noviembre',
    'diciembre',
  ];
  return '${date.day} de ${months[date.month - 1]} de ${date.year}';
}
