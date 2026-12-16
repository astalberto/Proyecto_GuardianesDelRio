import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/widgets/gdr_button.dart';
import 'package:guardianes_del_rio/core/widgets/gdr_common.dart';
import 'package:guardianes_del_rio/core/widgets/section_title.dart';

import '../../helpers/pump_app.dart';

// Un bloque de `GdrScreen` suele ser una columna con título, textos y un
// botón. El lector de pantalla los juntaba en un solo elemento, que era título
// y botón a la vez: tocar cualquier texto abría el botón (plan §2.1).

void main() {
  testWidgets('el lector de pantalla lee cada texto y cada botón aparte', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      GdrScreen(
        children: [
          Column(
            children: [
              const SectionTitle('Un título', count: '3'),
              const Text('Una explicación.'),
              GdrTextLink(label: 'Ver más', onPressed: () {}),
            ],
          ),
        ],
      ),
    );

    for (final label in ['Un título', '3', 'Una explicación.', 'Ver más']) {
      expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
    }
  });
}
