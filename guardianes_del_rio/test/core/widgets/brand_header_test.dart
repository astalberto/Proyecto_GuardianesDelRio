import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';
import 'package:guardianes_del_rio/core/widgets/brand_header.dart';

import '../../helpers/pump_app.dart';

void main() {
  testWidgets(
    'el chip dice "Gotas XP" donde cabe y "XP" si cortaría la marca',
    (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpGuardianesApp(tester, location: AppRoutes.home);
      Finder chip(String unit) => find.descendant(
        of: find.byType(BrandHeader),
        matching: find.textContaining(RegExp('^[0-9.]+ $unit\$')),
      );

      // En las pruebas cada letra mide 1 em: a 360 el nombre no deja lugar.
      expect(chip('XP'), findsOneWidget);
      expect(chip('Gotas XP'), findsNothing);
      // El lector de pantalla dice siempre la unidad entera (§10).
      expect(
        find.bySemanticsLabel(RegExp(r'^[0-9.]+ Gotas XP, ir a tu perfil$')),
        findsOneWidget,
      );

      // En una pantalla ancha cabe entera.
      tester.view.physicalSize = const Size(700 * 3, 760 * 3);
      tester.platformDispatcher.textScaleFactorTestValue = 1;
      await tester.pumpAndSettle();
      expect(chip('Gotas XP'), findsOneWidget);
      semantics.dispose();
    },
  );

  testWidgets('con "Gotas XP" en el chip, el nombre nunca se corta', (
    tester,
  ) async {
    // Medido en el emulador (2026-12-15): el nombre heredaba el espaciado
    // del tema, la medición no lo contaba y quedaba "Guardianes del …". En
    // las pruebas el límite está cerca de 510 de ancho: se recorre de a 2.
    await pumpGuardianesApp(tester, location: AppRoutes.home);
    tester.platformDispatcher.textScaleFactorTestValue = 1;
    final title = find.descendant(
      of: find.byType(BrandHeader),
      matching: find.text('Guardianes del Río'),
    );
    final fullChip = find.descendant(
      of: find.byType(BrandHeader),
      matching: find.textContaining(RegExp(r'^[0-9.]+ Gotas XP$')),
    );
    var sawFull = false;
    var sawShort = false;
    for (var width = 480.0; width <= 560; width += 2) {
      tester.view.physicalSize = Size(width * 3, 760 * 3);
      await tester.pump();
      final full = fullChip.evaluate().isNotEmpty;
      sawFull |= full;
      sawShort |= !full;
      if (full) {
        final paragraph = tester.renderObject<RenderParagraph>(title);
        expect(
          paragraph.didExceedMaxLines,
          isFalse,
          reason: 'a $width de ancho el chip dice "Gotas XP" y corta el nombre',
        );
      }
    }
    // El recorrido cruzó el límite: hubo anchos de los dos tipos.
    expect(sawFull, isTrue);
    expect(sawShort, isTrue);
  });
}
