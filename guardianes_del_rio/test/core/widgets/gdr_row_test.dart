import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/widgets/gdr_common.dart';

import '../../helpers/pump_app.dart';

// `GdrRow` reparte columnas iguales, pero con el texto al 130 % en un
// teléfono de 360 una palabra larga no cabe en un tercio de una tarjeta, y
// Flutter la partía a la mitad ("registrada-s"). Entonces las apila.

void main() {
  /// Por defecto, el ancho de adentro de la tarjeta héroe de un sector.
  Future<void> pumpRow(
    WidgetTester tester,
    List<String> labels, {
    double margin = 38,
  }) => pumpScreen(
    tester,
    ListView(
      padding: EdgeInsets.symmetric(horizontal: margin),
      children: [
        GdrRow(
          children: [
            for (final (index, label) in labels.indexed)
              GdrMetric(value: '${index + 1}', label: label),
          ],
        ),
      ],
    ),
  );

  Offset at(WidgetTester tester, String label) =>
      tester.getTopLeft(find.text(label));

  testWidgets('si una palabra no cabe en su columna, apila las métricas', (
    tester,
  ) async {
    await pumpRow(tester, [
      'sectores del recorrido',
      'especies registradas',
      'voces de vecinos',
    ]);

    final (first, second, third) = (
      at(tester, 'sectores del recorrido'),
      at(tester, 'especies registradas'),
      at(tester, 'voces de vecinos'),
    );
    expect(second.dx, first.dx);
    expect(third.dx, first.dx);
    expect(second.dy, greaterThan(first.dy));
    expect(third.dy, greaterThan(second.dy));
    expect(tester.takeException(), isNull);
  });

  testWidgets('si caben, quedan en una fila de columnas iguales', (
    tester,
  ) async {
    // La fuente de las pruebas dibuja cada letra de un em de ancho: con los
    // márgenes de la pantalla, en un tercio caben palabras de 4 letras.
    await pumpRow(tester, ['río', 'sol', 'agua'], margin: 20);

    final (first, second, third) = (
      at(tester, 'río'),
      at(tester, 'sol'),
      at(tester, 'agua'),
    );
    expect(second.dy, first.dy);
    expect(third.dy, first.dy);
    expect(second.dx - first.dx, closeTo(third.dx - second.dx, 0.5));
  });

  testWidgets('en una fila, todas las tarjetas tienen la misma altura', (
    tester,
  ) async {
    await pumpRow(tester, ['voces', 'retos vecinos y más']);

    final heights = {
      for (final metric in tester.widgetList(find.byType(GdrMetric)))
        tester.getSize(find.byWidget(metric)).height,
    };
    expect(heights, hasLength(1));
  });
}
