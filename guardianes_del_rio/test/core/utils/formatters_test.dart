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
}
