import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';
import 'package:guardianes_del_rio/core/widgets/brand_header.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/pump_app.dart';

const _lessonId = 'leccion-malacatos-1';

Finder _headerPoints(String text) =>
    find.descendant(of: find.byType(BrandHeader), matching: find.text(text));

/// Responde la pregunta actual tocando [option] y confirmando.
Future<void> _answer(WidgetTester tester, String option) async {
  await scrollAndTap(tester, find.text(option));
  expect(
    find.textContaining('seleccionada · Aún no confirmada'),
    findsOneWidget,
  );
  await scrollAndTap(tester, find.text('Confirmar respuesta'));
}

Future<void> _playWholeTrivia(WidgetTester tester) async {
  await _answer(tester, 'Porque hay comercio y recreación');
  expect(find.text('¡Correcto!'), findsOneWidget);
  await scrollAndTap(tester, find.text('Siguiente pregunta →'));

  expect(find.text('Pregunta 2 de 3'), findsOneWidget);
  await _answer(tester, 'Verdadero');
  // Error amable: dice cuál era, sin regañar.
  expect(find.text('Era la B: Falso'), findsOneWidget);
  await scrollAndTap(tester, find.text('Siguiente pregunta →'));

  await _answer(tester, 'El sauce');
  await scrollAndTap(tester, find.text('Ver mi resultado →'));
}

void main() {
  testWidgets(
    'la trivia corrige al instante y el resultado suma lo que dio el backend',
    (tester) async {
      final app = await pumpGuardianesApp(
        tester,
        location: AppRoutes.trivia(_lessonId),
        rules: mvpProgressRules(),
      );
      expect(find.text('Pregunta 1 de 3'), findsOneWidget);
      expect(find.text('+20 Gotas XP al terminar'), findsOneWidget);

      await _playWholeTrivia(tester);

      expect(app.location, AppRoutes.triviaResult(_lessonId));
      expect(find.text('¡Tu conocimiento suma!'), findsOneWidget);
      expect(find.text('Acertaste 2 de 3 preguntas.'), findsOneWidget);
      // 3 respuestas × 2 + reto diario 50 + trivia 20 = 76.
      expect(find.textContaining('+76'), findsOneWidget);
      await scrollTo(tester, find.text('Nueva insignia: Primera trivia'));
      expect(find.text('Nueva insignia: Primera trivia'), findsOneWidget);
      expect(
        find.text('Misión cumplida: Responde 3 preguntas'),
        findsOneWidget,
      );
      expect(_headerPoints('76 XP'), findsOneWidget, reason: 'Cabecera al día');
    },
  );

  testWidgets('repetir la trivia el mismo día no suma y lo explica', (
    tester,
  ) async {
    final app = await pumpGuardianesApp(
      tester,
      location: AppRoutes.trivia(_lessonId),
      rules: mvpProgressRules(),
    );
    await _playWholeTrivia(tester);

    app.router.go(AppRoutes.trivia(_lessonId));
    await tester.pumpAndSettle();
    await _playWholeTrivia(tester);

    expect(
      find.textContaining('Hoy ya sumaste Gotas XP con esta trivia'),
      findsOneWidget,
    );
    expect(_headerPoints('76 XP'), findsOneWidget);
  });

  testWidgets('el resultado sin haber jugado invita a jugar', (tester) async {
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.triviaResult(_lessonId),
    );

    expect(find.text('Todavía no hay resultado'), findsOneWidget);
    expect(find.text('Ir a la trivia'), findsOneWidget);
  });
}
