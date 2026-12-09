import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/entities/player_progress.dart';
import 'package:guardianes_del_rio/core/domain/events/event_result.dart';
import 'package:guardianes_del_rio/core/domain/events/progress_event.dart';
import 'package:guardianes_del_rio/core/domain/repositories/progress_event_repository.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';
import 'package:guardianes_del_rio/core/widgets/reward_widgets.dart';

import '../../../helpers/pump_app.dart';
import '../../../helpers/scripted_progress.dart';

/// Sin conexión y sin cola: el envío falla.
final class _BrokenProgress implements ProgressEventRepository {
  @override
  Future<EventResult> submit(ProgressEvent event) =>
      Future.error(const NetworkFailure());

  @override
  Stream<PlayerProgress> watchProgress(String uid) => const Stream.empty();

  @override
  Future<void> sendPending(String uid) async {}

  @override
  int pendingCount(String uid) => 0;
}

Finder _rewardHero(String text) => find.descendant(
  of: find.byType(RewardHeroCard),
  matching: find.textContaining(text),
);

Future<void> _seeResult(WidgetTester tester) async {
  await scrollAndTap(tester, find.text('Ver mi resultado →'));
  expect(find.text('¡Reto completado!'), findsOneWidget);
}

/// Centro de la celda [row], [column] del tablero de la sopa de letras.
Offset _cell(WidgetTester tester, int row, int column, int size) {
  final board = tester.getRect(find.byKey(const Key('word-search-board')));
  final side = board.width / size;
  return board.topLeft + Offset((column + 0.5) * side, (row + 0.5) * side);
}

void main() {
  testWidgets('sopa de letras: tocando y arrastrando, suma y no repite', (
    tester,
  ) async {
    await pumpGuardianesApp(tester, location: AppRoutes.game('A5-wordsearch'));

    expect(find.text('0 de 2 palabras'), findsOneWidget);
    expect(find.text('+30 Gotas XP al terminar'), findsOneWidget);
    expect(find.bySemanticsLabel('Volver a Retos'), findsOneWidget);
    await scrollTo(tester, find.byKey(const Key('word-search-board')));

    // Primera y última letra.
    await tester.tapAt(_cell(tester, 0, 0, 4));
    await tester.pump();
    expect(
      find.text('Ahora toca la última letra de la palabra.'),
      findsOneWidget,
    );
    await tester.tapAt(_cell(tester, 0, 3, 4));
    await tester.pumpAndSettle();
    expect(find.text('¡Encontraste LOJA!'), findsOneWidget);

    // Arrastrando, de abajo hacia arriba (al revés).
    final from = _cell(tester, 3, 0, 4);
    await tester.dragFrom(from, _cell(tester, 1, 0, 4) - from);
    await tester.pumpAndSettle();
    expect(find.text('2 de 2 palabras'), findsOneWidget);

    await _seeResult(tester);
    expect(_rewardHero('+30'), findsOneWidget);

    await scrollAndTap(tester, find.text('Jugar otra vez'));
    expect(find.text('0 de 2 palabras'), findsOneWidget);
    await scrollTo(tester, find.byKey(const Key('word-search-board')));
    await tester.tapAt(_cell(tester, 0, 0, 4));
    await tester.tapAt(_cell(tester, 0, 3, 4));
    await tester.tapAt(_cell(tester, 1, 0, 4));
    await tester.tapAt(_cell(tester, 3, 0, 4));
    await tester.pumpAndSettle();
    await _seeResult(tester);
    expect(_rewardHero('Hoy este reto ya no suma'), findsOneWidget);
  });

  testWidgets('crucigrama: corrige el largo y llena la cuadrícula', (
    tester,
  ) async {
    await pumpGuardianesApp(tester, location: AppRoutes.game('C7-crossword'));

    // Primero va la horizontal: CAUCE.
    expect(find.text('Camino por donde corre el río'), findsWidgets);
    await tester.enterText(find.byKey(const Key('crossword-answer')), 'rio');
    await scrollAndTap(tester, find.text('Comprobar'));
    expect(find.textContaining('La respuesta tiene 5 letras'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('crossword-answer')), 'cauce');
    await scrollAndTap(tester, find.text('Comprobar'));
    expect(find.text('1 de 2 pistas'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('crossword-answer')), 'agua');
    await scrollAndTap(tester, find.text('Comprobar'));
    expect(find.text('2 de 2 pistas'), findsOneWidget);

    await _seeResult(tester);
    await scrollTo(tester, find.text('Para recordar'));
    expect(
      find.text('Cuidar el río Zamora es proteger la vida.'),
      findsOneWidget,
    );
  });

  testWidgets('¿Esto se reporta?: explica, cita la fuente y lleva a reportar', (
    tester,
  ) async {
    final app = await pumpGuardianesApp(
      tester,
      location: AppRoutes.game('GDR-reportar'),
    );

    expect(find.text('Tarjeta 1 de 3'), findsOneWidget);
    await scrollAndTap(tester, find.text('No hace falta'));
    expect(
      find.text('Elegiste «No hace falta», pero es «Repórtalo».'),
      findsOneWidget,
    );
    expect(find.text('Repórtalo como «Aguas sucias».'), findsOneWidget);
    expect(
      find.text('Fuente: periódico del taller · Comil (C4)'),
      findsOneWidget,
    );
    expect(find.text('Repórtalo'), findsNothing, reason: 'ya se respondió');

    await scrollAndTap(tester, find.text('Siguiente tarjeta →'));
    expect(find.text('Tarjeta 2 de 3'), findsOneWidget);
    await scrollAndTap(tester, find.text('Aléjate y luego repórtalo'));
    expect(
      find.text('¡Correcto! Es «Aléjate y luego repórtalo».'),
      findsOneWidget,
    );

    await scrollAndTap(tester, find.text('Siguiente tarjeta →'));
    await scrollAndTap(tester, find.text('No hace falta'));
    expect(find.textContaining('Acertaste 2 de 3 tarjetas.'), findsOneWidget);

    await _seeResult(tester);
    expect(find.text('¿Viste algo así en el río?'), findsOneWidget);
    await scrollAndTap(tester, find.text('Hacer un reporte'));
    expect(app.location, AppRoutes.newReport);
  });

  testWidgets(
    'Mitos y datos: la tarjeta se desliza o se responde con botones',
    (tester) async {
      await pumpGuardianesApp(tester, location: AppRoutes.game('GDR-mitos'));

      expect(find.text('← Mito   ·   Dato →'), findsOneWidget);
      await scrollTo(tester, find.byKey(const Key('classify-card')));
      await tester.drag(
        find.byKey(const Key('classify-card')),
        const Offset(-200, 0),
      );
      await tester.pumpAndSettle();
      expect(find.text('¡Correcto! Es «Mito».'), findsOneWidget);
      expect(
        find.text('Fuente: periódico del taller · La Tebaida (A3)'),
        findsOneWidget,
      );

      await scrollAndTap(tester, find.text('Siguiente tarjeta →'));
      await scrollAndTap(tester, find.text('Dato'));
      expect(find.text('¡Correcto! Es «Dato».'), findsOneWidget);
      expect(find.textContaining('Acertaste 2 de 2 tarjetas.'), findsOneWidget);
      await _seeResult(tester);
    },
  );

  testWidgets('¿Cuánto crees?: se ajusta, se comprueba y dice qué tan cerca', (
    tester,
  ) async {
    await pumpGuardianesApp(tester, location: AppRoutes.game('GDR-estimar'));

    expect(find.text('Dato 1 de 2'), findsOneWidget);
    expect(find.text('75 l/m²'), findsOneWidget, reason: 'empieza a la mitad');
    await scrollAndTap(tester, find.bySemanticsLabel('Subir un paso'));
    await scrollAndTap(tester, find.bySemanticsLabel('Subir un paso'));
    expect(
      tester.widget<Text>(find.byKey(const Key('estimate-value'))).data,
      '77 l/m²',
    );
    await scrollAndTap(tester, find.text('Comprobar'));
    expect(
      find.text('¡Justo! Dijiste 77 l/m² y el dato es 76,6 l/m².'),
      findsOneWidget,
    );
    expect(
      find.text('Fuente: periódico del taller · Puerta de la Ciudad (B2)'),
      findsOneWidget,
    );

    await scrollAndTap(tester, find.text('Siguiente dato →'));
    expect(find.text('Dato 2 de 2'), findsOneWidget);
    await scrollAndTap(tester, find.text('Comprobar'));
    expect(find.text('Cerca: dijiste 50 % y el dato es 70 %.'), findsOneWidget);
    expect(
      find.textContaining('Quedaste justo o muy cerca en 1 de 2 datos.'),
      findsOneWidget,
    );
    await _seeResult(tester);
  });

  testWidgets('Limpiador contra reloj: resta segundos, sigue y guarda récord', (
    tester,
  ) async {
    await pumpGuardianesApp(tester, location: AppRoutes.game('GDR-limpiador'));

    // El HUD arriba deja el río entero a la vista.
    await tester.ensureVisible(find.text('BASURA SACADA'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Contrarreloj · 60 s'));
    await tester.pump();
    expect(find.text('60 s'), findsOneWidget);
    expect(find.text('RÉCORD'), findsOneWidget);

    // Desde aquí el río se mueve: se avanza cuadro a cuadro.
    final slot = find.byKey(const ValueKey('river-slot-2'));
    final before = tester.getTopLeft(slot).dy;
    await tester.pump(const Duration(seconds: 1));
    expect(tester.getTopLeft(slot).dy, greaterThan(before));
    expect(find.text('59 s'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('river-slot-1')));
    await tester.pump();
    expect(
      find.text('Pez: es parte del río. Pierdes 3 segundos.'),
      findsOneWidget,
    );
    expect(find.text('56 s'), findsOneWidget);

    await tester.tap(slot);
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('river-slot-3')));
    await tester.pump();
    expect(find.text('2 basuras · meta 2'), findsOneWidget);
    expect(find.text('Ver mi resultado →'), findsNothing, reason: 'sigue');

    // Se acaba el tiempo: el río se detiene y el récord queda guardado.
    await tester.pump(const Duration(seconds: 60));
    await tester.pumpAndSettle();
    expect(find.text('0 s'), findsOneWidget);
    expect(find.textContaining('¡Es tu nuevo récord!'), findsOneWidget);
    await _seeResult(tester);
  });

  testWidgets('Limpiador: si se acaba el tiempo sin la meta, se reintenta', (
    tester,
  ) async {
    await pumpGuardianesApp(tester, location: AppRoutes.game('GDR-limpiador'));

    await tester.ensureVisible(find.text('BASURA SACADA'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Contrarreloj · 60 s'));
    await tester.pump(const Duration(seconds: 61));
    await tester.pumpAndSettle();

    expect(find.text('Se acabó el tiempo'), findsOneWidget);
    expect(find.text('Ver mi resultado →'), findsNothing);
    // Sin tiempo el río vuelve a moverse: se avanza cuadro a cuadro.
    await tester.ensureVisible(find.text('Jugar sin tiempo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jugar sin tiempo'));
    await tester.pump();
    expect(find.text('BASURA SACADA'), findsOneWidget);
    expect(find.text('Se acabó el tiempo'), findsNothing);
  });

  testWidgets('Limpiador con "reducir movimiento": quieto y sin tiempo', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpGuardianesApp(tester, location: AppRoutes.game('GDR-limpiador'));

    await scrollAndTap(tester, find.text('Sin tiempo'));
    final slot = find.byKey(const ValueKey('river-slot-0'));
    await scrollTo(tester, slot);
    final before = tester.getTopLeft(slot);
    await tester.pump(const Duration(seconds: 2));
    expect(tester.getTopLeft(slot), before);

    await tester.tap(slot);
    await tester.tap(find.byKey(const ValueKey('river-slot-2')));
    await tester.pumpAndSettle();
    expect(find.text('2 de 2 basuras'), findsOneWidget);
    await _seeResult(tester);
  });

  testWidgets('si no se puede guardar, lo dice y deja reintentar', (
    tester,
  ) async {
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.game('GDR-mitos'),
      progress: _BrokenProgress(),
    );

    await scrollAndTap(tester, find.text('Mito'));
    await scrollAndTap(tester, find.text('Siguiente tarjeta →'));
    await scrollAndTap(tester, find.text('Dato'));
    await scrollAndTap(tester, find.text('Ver mi resultado →'));

    expect(
      find.text(
        'No pudimos guardar tu resultado. Inténtalo otra vez en un momento.',
      ),
      findsOneWidget,
    );
    expect(find.text('¡Reto completado!'), findsNothing);
    expect(find.text('Ver mi resultado →'), findsOneWidget);
  });

  testWidgets(
    'si el servidor rechaza el reto (422), termina sin invitar a reintentar',
    (tester) async {
      await pumpGuardianesApp(
        tester,
        location: AppRoutes.game('GDR-mitos'),
        progress: ScriptedProgress(rejects: {ProgressEventType.gameCompleted}),
      );

      await scrollAndTap(tester, find.text('Mito'));
      await scrollAndTap(tester, find.text('Siguiente tarjeta →'));
      await scrollAndTap(tester, find.text('Dato'));
      await _seeResult(tester);

      expect(find.textContaining('Inténtalo otra vez'), findsNothing);
      expect(
        _rewardHero(
          'No pudimos registrar este reto, así que no sumó Gotas XP.',
        ),
        findsOneWidget,
      );
      await scrollTo(tester, find.text('No se pudo registrar'));
      expect(find.text('No se pudo registrar'), findsOneWidget);
    },
  );
}
