import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/utils/formatters.dart';

void main() {
  test('formatThousands separa los miles con punto', () {
    expect(formatThousands(0), '0');
    expect(formatThousands(50), '50');
    expect(formatThousands(999), '999');
    expect(formatThousands(1240), '1.240');
    expect(formatThousands(1000000), '1.000.000');
    expect(formatThousands(-1500), '-1.500');
  });

  test('formatReward lleva signo y unidad', () {
    expect(formatReward(50), '+50 Gotas XP');
    expect(formatReward(1240), '+1.240 Gotas XP');
  });

  test('formatFlow usa punto y no deja en cero un río muy bajo', () {
    expect(formatFlow(14.24), '14.2');
    expect(formatFlow(0.1), '0.1');
    expect(formatFlow(0.04), '0.04');
    expect(formatFlow(0), '0.0');
  });

  test('formatHour usa 24 horas con dos dígitos', () {
    expect(formatHour(DateTime(2026, 12, 12, 7, 5)), '07:05');
    expect(formatHour(DateTime(2026, 12, 12, 19)), '19:00');
  });

  test('capitalized cambia solo la primera letra', () {
    expect(capitalized('río Malacatos (sur)'), 'Río Malacatos (sur)');
    expect(capitalized(''), '');
  });
}
