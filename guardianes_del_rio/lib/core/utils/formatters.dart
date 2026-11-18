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
