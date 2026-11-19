import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';

import 'helpers/pump_app.dart';

void main() {
  testWidgets('los textos del sistema se leen en español de Ecuador', (
    tester,
  ) async {
    await pumpGuardianesApp(tester, location: AppRoutes.newReportAt('A3'));
    await scrollTo(tester, find.byType(TextField));

    final context = tester.element(find.byType(TextField));
    expect(Localizations.localeOf(context), const Locale('es', 'EC'));
    expect(
      MaterialLocalizations.of(context).modalBarrierDismissLabel,
      'Descartar',
      reason: 'El lector de pantalla decía "Dismiss" en las hojas inferiores',
    );
    expect(
      find.bySemanticsLabel('Quedan 500 caracteres'),
      findsOneWidget,
      reason: 'Antes se leía "500 characters remaining"',
    );
  });
}
