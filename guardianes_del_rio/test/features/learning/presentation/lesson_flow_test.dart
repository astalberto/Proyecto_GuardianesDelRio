import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/events/event_result.dart';
import 'package:guardianes_del_rio/core/domain/events/progress_event.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';
import 'package:guardianes_del_rio/core/widgets/reward_widgets.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/pump_app.dart';
import '../../../helpers/scripted_progress.dart';

const _lessonId = 'leccion-inundaciones-1';

/// Recorre la lección de inundaciones hasta "Terminar lección".
Future<void> _finishLesson(WidgetTester tester) async {
  await scrollAndTap(tester, find.text('Siguiente →'));
  await scrollAndTap(tester, find.text('Siguiente →'));
  await scrollAndTap(tester, find.text('La basura que tapa su camino'));
  await scrollAndTap(tester, find.text('Comprobar'));
  await scrollAndTap(tester, find.text('Terminar lección'));
}

Finder _rewardHero(String text) =>
    find.descendant(of: find.byType(RewardHeroCard), matching: find.text(text));

void main() {
  testWidgets(
    'si el servidor rechaza la lección (422), termina sin invitar a reintentar',
    (tester) async {
      await pumpGuardianesApp(
        tester,
        location: AppRoutes.lesson(_lessonId),
        rules: mvpProgressRules(),
        progress: ScriptedProgress(
          rejects: {ProgressEventType.lessonCompleted},
          statuses: {ProgressEventType.questionAnswered: EventStatus.duplicate},
        ),
      );

      await _finishLesson(tester);

      expect(find.textContaining('Inténtalo otra vez'), findsNothing);
      expect(find.text('¡Lección completada!'), findsOneWidget);
      expect(
        _rewardHero(
          'No pudimos registrar esta lección, así que no sumó Gotas XP.',
        ),
        findsOneWidget,
      );
      await scrollTo(tester, find.text('No se pudo registrar'));
      expect(find.text('No se pudo registrar'), findsOneWidget);
    },
  );

  testWidgets('sin internet, la lección dice que sus Gotas XP llegan después', (
    tester,
  ) async {
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.lesson(_lessonId),
      rules: mvpProgressRules(),
      progress: ScriptedProgress(
        statuses: {
          ProgressEventType.lessonCompleted: EventStatus.pending,
          ProgressEventType.questionAnswered: EventStatus.pending,
        },
      ),
    );

    await _finishLesson(tester);

    expect(
      _rewardHero('Tus Gotas XP se suman cuando vuelva el internet.'),
      findsOneWidget,
    );
    expect(find.textContaining('Ya habías terminado'), findsNothing);
    await scrollTo(tester, find.text('Sin internet'));
    expect(find.text('Sin internet'), findsOneWidget);
  });

  testWidgets('sin cuenta, la lección no dice que ya se había terminado', (
    tester,
  ) async {
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.lesson(_lessonId),
      rules: mvpProgressRules(),
      progress: ScriptedProgress(
        statuses: {
          ProgressEventType.lessonCompleted: EventStatus.notCounted,
          ProgressEventType.questionAnswered: EventStatus.notCounted,
        },
      ),
    );

    await _finishLesson(tester);

    expect(
      _rewardHero(
        'Sin cuenta, las lecciones no suman Gotas XP. Con una, tu avance '
        'queda guardado.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Ya habías terminado'), findsNothing);
  });

  testWidgets(
    'la lección avanza paso a paso, pide comprobar las preguntas y premia',
    (tester) async {
      final app = await pumpGuardianesApp(
        tester,
        location: AppRoutes.lesson('leccion-inundaciones-1'),
        rules: mvpProgressRules(),
      );
      expect(find.text('Paso 1 de 3'), findsOneWidget);

      // Nivel 2 de lectura plegado (plan §2.2): el texto de la portada del
      // periódico que cita el paso (ADR-0019).
      expect(find.textContaining('crecimiento poblacional'), findsNothing);
      await scrollAndTap(tester, find.text('Saber más'));
      expect(find.textContaining('crecimiento poblacional'), findsOneWidget);

      await scrollAndTap(tester, find.text('Siguiente →'));
      await scrollAndTap(tester, find.text('Siguiente →'));
      expect(find.text('Paso 3 de 3'), findsOneWidget);
      expect(
        find.text('Comprueba tus respuestas para seguir.'),
        findsOneWidget,
      );

      await scrollAndTap(tester, find.text('La basura que tapa su camino'));
      await scrollAndTap(tester, find.text('Comprobar'));
      expect(find.text('¡Correcto!'), findsOneWidget);

      await scrollAndTap(tester, find.text('Terminar lección'));

      expect(find.text('¡Lección completada!'), findsOneWidget);
      // Respuesta 2 + lección 30.
      expect(find.textContaining('+32'), findsOneWidget);
      await scrollTo(tester, find.text('Nueva insignia: Lector del río'));
      expect(find.text('Nueva insignia: Lector del río'), findsOneWidget);

      // La trivia de una lección se queda en la rama de Inicio (ADR-0037).
      await scrollAndTap(tester, find.text('Hacer la trivia →'));
      expect(app.location, AppRoutes.lessonTrivia('leccion-inundaciones-1'));
    },
  );

  testWidgets('volver al paso anterior no pierde lo respondido', (
    tester,
  ) async {
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.lesson('leccion-inundaciones-1'),
    );
    await scrollAndTap(tester, find.text('Siguiente →'));
    expect(find.text('Paso 2 de 3'), findsOneWidget);

    await scrollAndTap(tester, find.text('← Paso anterior'));
    expect(find.text('Paso 1 de 3'), findsOneWidget);
  });
}
