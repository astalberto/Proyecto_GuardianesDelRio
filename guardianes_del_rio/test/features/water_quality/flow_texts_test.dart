import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/entities/river_flow.dart';
import 'package:guardianes_del_rio/features/water_quality/presentation/flow_texts.dart';

import '../../helpers/fake_river_flow_repository.dart';

// Un sábado a mediodía. Los puntos van cada 3 horas desde las 10:00.
final _now = DateTime(2026, 12, 12, 11, 55);

ReachFlow _flow(List<double> flows) => testReachFlow(
  testForecast(from: DateTime(2026, 12, 12, 10), flows: flows),
  now: _now,
);

void main() {
  test('el tramo se elige con una palabra (E-13)', () {
    expect(reachPlace('río Malacatos (centro)'), 'Centro');
    expect(reachPlace('río Zamora (norte)'), 'Norte');
    expect(reachPlace('río Jipiro'), 'Río Jipiro');
  });

  test('nombra los días contados desde hoy', () {
    String day(int month, int day) =>
        dayName(DateTime(2026, month, day, 1), _now);

    expect(day(12, 11), 'ayer');
    expect(day(12, 12), 'hoy');
    expect(day(12, 13), 'mañana');
    expect(day(12, 14), 'lunes 14');
    // El cambio de año no rompe la cuenta.
    expect(dayName(DateTime(2027), DateTime(2026, 12, 31, 23, 59)), 'mañana');
  });

  test('dice cuándo, con la fecha completa si queda lejos', () {
    expect(momentText(DateTime(2026, 12, 12, 19), _now), 'hoy a las 19:00');
    expect(
      momentText(DateTime(2026, 12, 14, 13), _now),
      'el lunes 14 a las 13:00',
    );
    expect(
      momentText(DateTime(2026, 12, 3, 7, 5), _now),
      'el 3 de diciembre de 2026 a las 07:05',
    );
  });

  group('el resumen', () {
    test('un río tranquilo dice cuánta agua es y hasta cuándo llega', () {
      expect(
        flowSummary(_flow([0.9, 1.2, 0.8, ...List.filled(22, 0.8)])),
        'Cada segundo pasan unos 900 litros de agua. El pronóstico llega '
        'hasta el martes 15 y no muestra una crecida.',
      );
    });

    test('si sube sin llegar a la vigilancia, dice cuánto y cuándo', () {
      expect(
        flowSummary(_flow([0.9, 3.1, 11.2, 4.0])),
        contains(
          'Se espera que suba hasta 11.2 m³/s hoy a las 16:00, sin llegar al '
          'nivel de vigilancia.',
        ),
      );
    });

    test('si baja, lo dice', () {
      expect(
        flowSummary(_flow([7.1, 5.0, 3.0, 2.0, 1.8, 1.7])),
        'Cada segundo pasan unos 7100 litros de agua. Se espera que vaya '
        'bajando hasta mañana.',
      );
    });

    test('en vigilancia y en alerta dice qué hacer', () {
      expect(
        flowSummary(_flow([2, 24.6, 3])),
        'El máximo previsto, hoy a las 13:00, pasa el nivel de vigilancia: '
        'puede haber una crecida. Mantente lejos de la orilla.',
      );
      expect(
        flowSummary(_flow([2, 44.6, 3])),
        allOf(
          startsWith(
            'El máximo previsto, hoy a las 13:00, pasa el nivel de alerta: '
            'puede haber una crecida fuerte.',
          ),
          contains('ni cruces el río'),
        ),
      );
    });

    test('si el máximo es ahora, no lo anuncia como algo que vendrá', () {
      expect(
        flowSummary(_flow([24.6, 12, 3])),
        startsWith('El caudal estimado ya pasa el nivel de vigilancia'),
      );
    });

    test('los litros se redondean y no llevan punto de miles', () {
      String liters(double flow) =>
          flowSummary(_flow([flow, flow])).split('. ').first;

      expect(liters(0), 'Según el modelo, casi no pasa agua');
      expect(liters(0.08), 'Cada segundo pasan unos 80 litros de agua');
      expect(liters(1.84), 'Cada segundo pasan unos 1800 litros de agua');
      expect(liters(15.2), 'Cada segundo pasan unos 15 mil litros de agua');
    });
  });

  test('el gráfico tiene su frase para el lector de pantalla', () {
    expect(
      flowChartLabel(_flow([0.9, 1.2, 0.8])),
      'Gráfico del caudal estimado hasta hoy a las 16:00, en metros cúbicos '
      'por segundo: 0.9 ahora y un máximo de 1.2, hoy a las 13:00. El nivel '
      'de vigilancia es 21.8.',
    );
    expect(
      flowChartLabel(_flow([44.6, 12])),
      allOf(contains('44.6, ahora.'), endsWith('El nivel de alerta es 30.6.')),
    );
  });

  test('un día sin cambios muestra un solo valor', () {
    final day = DateTime(2026, 12, 12);
    expect(
      dayFlowText(DayFlow(day: day, min: 0.9, max: 1.2)),
      '0.9 a 1.2 m³/s',
    );
    expect(dayFlowText(DayFlow(day: day, min: 0.91, max: 0.94)), '0.9 m³/s');
  });
}
