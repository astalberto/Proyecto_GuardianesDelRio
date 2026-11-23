import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/entities/player_progress.dart';
import 'package:guardianes_del_rio/core/domain/events/event_result.dart';
import 'package:guardianes_del_rio/core/domain/events/progress_event.dart';
import 'package:guardianes_del_rio/core/domain/repositories/progress_event_repository.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';
import 'package:guardianes_del_rio/core/theme/app_icons.dart';
import 'package:guardianes_del_rio/core/widgets/reward_widgets.dart';

import '../../../helpers/pump_app.dart';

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
  expect(find.text('¡Juego completado!'), findsOneWidget);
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
    expect(
      _rewardHero('Hoy ya sumaste Gotas XP con este juego'),
      findsOneWidget,
    );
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

  testWidgets('detective: lo que no era se marca amable y se sigue', (
    tester,
  ) async {
    await pumpGuardianesApp(tester, location: AppRoutes.game('A5-detective'));

    expect(find.text('Parte 1 de 2'), findsOneWidget);
    await scrollAndTap(tester, find.text('Los peces nadaron'));
    expect(
      find.textContaining('no es una de las que buscamos'),
      findsOneWidget,
    );
    expect(find.text('No era'), findsOneWidget);

    await scrollAndTap(tester, find.text('Llovió muy fuerte'));
    await scrollAndTap(tester, find.text('Basura en el cauce'));
    expect(find.text('¡Parte resuelta!'), findsOneWidget);
    await scrollAndTap(tester, find.text('Siguiente parte →'));

    expect(find.text('Parte 2 de 2'), findsOneWidget);
    await scrollAndTap(tester, find.text('da vida'));
    await _seeResult(tester);
    expect(_rewardHero('+30'), findsOneWidget);
  });

  testWidgets('laberinto: hay que destapar la alcantarilla para pasar', (
    tester,
  ) async {
    await pumpGuardianesApp(tester, location: AppRoutes.game('A5-maze'));

    Future<void> move(IconData arrow) async {
      await scrollAndTap(tester, find.byIcon(arrow));
    }

    await move(AppIcons.arrowDown);
    expect(
      find.text('Por ahí no pasa el agua. Busca otro camino.'),
      findsOneWidget,
    );
    await move(AppIcons.arrowRight);
    await move(AppIcons.arrowRight);
    expect(find.textContaining('¡Destapaste la alcantarilla!'), findsOneWidget);
    await move(AppIcons.arrowRight);
    await move(AppIcons.arrowDown);
    await move(AppIcons.arrowDown);

    expect(find.text('¡El agua llegó al Río!'), findsOneWidget);
    await _seeResult(tester);
  });

  testWidgets('une con líneas: suelta lo que no es pareja', (tester) async {
    await pumpGuardianesApp(tester, location: AppRoutes.game('C7-match'));

    await scrollAndTap(tester, find.text('Río Zamora'));
    await scrollAndTap(tester, find.text('Basura en el agua'));
    expect(
      find.text('Esas dos no van juntas. Prueba otra combinación.'),
      findsOneWidget,
    );

    await scrollAndTap(tester, find.text('El río principal de Loja'));
    await scrollAndTap(tester, find.text('Río Zamora'));
    expect(find.text('¡Pareja correcta!'), findsOneWidget);
    await scrollAndTap(tester, find.text('Contaminación'));
    await scrollAndTap(tester, find.text('Basura en el agua'));

    expect(find.text('2 de 2 parejas'), findsOneWidget);
    await _seeResult(tester);
  });

  testWidgets('Limpiador: el río se mueve al empezar y la basura suma', (
    tester,
  ) async {
    await pumpGuardianesApp(tester, location: AppRoutes.game('GDR-limpiador'));

    // Desde aquí el río se mueve hasta ganar: se avanza cuadro a cuadro.
    // El HUD arriba deja el río entero a la vista.
    await tester.ensureVisible(find.text('BASURA SACADA'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Empezar a limpiar'));
    await tester.pump();
    final slot = find.byKey(const ValueKey('river-slot-2'));
    final before = tester.getTopLeft(slot).dy;
    await tester.pump(const Duration(seconds: 1));
    expect(tester.getTopLeft(slot).dy, greaterThan(before));

    await tester.tap(find.byKey(const ValueKey('river-slot-1')));
    await tester.pump();
    expect(
      find.text('Pez: no es basura, es parte del río. Sigue su camino.'),
      findsOneWidget,
    );
    await tester.tap(slot);
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('river-slot-3')));
    await tester.pump();

    // Al terminar, el río se detiene.
    await tester.pumpAndSettle();
    expect(find.text('2 de 2 basuras'), findsOneWidget);
    await _seeResult(tester);
  });

  testWidgets('Limpiador con "reducir movimiento": quieto y sin botón', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpGuardianesApp(tester, location: AppRoutes.game('GDR-limpiador'));

    expect(find.text('Empezar a limpiar'), findsNothing);
    final slot = find.byKey(const ValueKey('river-slot-0'));
    await scrollTo(tester, slot);
    final before = tester.getTopLeft(slot);
    await tester.pump(const Duration(seconds: 2));
    expect(tester.getTopLeft(slot), before);

    await tester.tap(slot);
    await tester.tap(find.byKey(const ValueKey('river-slot-2')));
    await tester.pumpAndSettle();
    expect(find.text('2 de 2 basuras'), findsOneWidget);
  });

  testWidgets('si no se puede guardar, lo dice y deja reintentar', (
    tester,
  ) async {
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.game('C7-match'),
      progress: _BrokenProgress(),
    );

    await scrollAndTap(tester, find.text('Río Zamora'));
    await scrollAndTap(tester, find.text('El río principal de Loja'));
    await scrollAndTap(tester, find.text('Contaminación'));
    await scrollAndTap(tester, find.text('Basura en el agua'));
    await scrollAndTap(tester, find.text('Ver mi resultado →'));

    expect(
      find.text(
        'No pudimos guardar tu resultado. Inténtalo otra vez en un momento.',
      ),
      findsOneWidget,
    );
    expect(find.text('¡Juego completado!'), findsNothing);
    expect(find.text('Ver mi resultado →'), findsOneWidget);
  });
}
