import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/game.dart';

import '../../../helpers/fake_game_repository.dart';
import '../../../helpers/pump_app.dart';

// Los retos de ADR-0038 de punta a punta, a 360 de ancho y con el texto al
// 130 % (pumpGuardianesApp).

BridgeConfig _bridge() => BridgeConfig(
  goal: 2,
  capacity: 2,
  travelTime: const Duration(seconds: 4),
  timeLimit: const Duration(seconds: 20),
  items: const [
    RiverItem(name: 'Funda', isTrash: true, iconName: 'bag'),
    RiverItem(name: 'Pez', isTrash: false, iconName: 'fish'),
  ],
  explanation: 'La basura atorada desborda el río.',
  sourceLabel: 'Puerta de la Ciudad (B2)',
);

DrainConfig _drain() => DrainConfig(
  categories: const [
    ClassifyCategory(id: 'organic', label: 'Orgánico', iconName: 'leaf'),
    ClassifyCategory(
      id: 'apart',
      label: 'Aparte, a un punto de recolección',
      iconName: 'warning',
    ),
  ],
  cards: const [
    ClassifyCard(
      text: 'Pilas recargables gastadas',
      answer: 'apart',
      explanation: 'La pila usada es un desecho peligroso.',
      sourceLabel: 'Ministerio del Ambiente · Acuerdo 022 de 2013',
      sourceUrl: 'https://faolex.fao.org/docs/pdf/ecu139960.pdf',
      iconName: 'battery',
    ),
    ClassifyCard(
      text: 'Cáscaras de fruta',
      answer: 'organic',
      explanation: 'Van con lo orgánico.',
      sourceLabel: 'Capulí I (A2)',
      iconName: 'peel',
    ),
    ClassifyCard(
      text: 'Medicinas vencidas',
      answer: 'apart',
      explanation: 'Nunca al inodoro ni al desagüe.',
      sourceLabel: 'INEC · Información ambiental en hogares 2014',
      sourceUrl: 'https://www.ecuadorencifras.gob.ec/hogares/',
      iconName: 'pill',
    ),
  ],
  timePerCard: const Duration(seconds: 10),
  explanation: 'Lo peligroso nunca va al río.',
);

RiverbankChoice _choice(String label, {required bool good}) => RiverbankChoice(
  label: label,
  isGood: good,
  explanation: 'Por qué: $label.',
  iconName: good ? 'tree' : 'debris',
  sourceLabel: 'Capulí I (A2)',
);

RiverbankConfig _riverbank() => RiverbankConfig([
  RiverbankStretch(
    place: 'Capulí I',
    problem: 'La orilla se desmorona junto al sendero.',
    choices: [
      _choice('Rellenar con escombros', good: false),
      _choice('Sembrar sauces y faiques', good: true),
    ],
    visitor: const RiverbankVisitor(
      message: 'Volvió el mirlo',
      iconName: 'bird',
    ),
  ),
  RiverbankStretch(
    place: 'Parque Jipiro',
    problem: 'Un claro perdió sus árboles.',
    choices: [
      _choice('Sembrar guayacanes y cedros', good: true),
      _choice('Quitar los arbustos', good: false),
    ],
    visitor: const RiverbankVisitor(
      message: 'Volvieron las aves',
      iconName: 'rabbit',
    ),
  ),
], explanation: 'Las plantas nativas sostienen la orilla.');

FakeGameRepository _games() => FakeGameRepository([
  for (final game in sampleGames())
    if (game.id != 'GDR') game,
  Game(
    id: 'GDR',
    title: 'Retos de Guardianes del Río',
    featured: true,
    activities: [
      GameActivity(
        id: 'GDR-puente',
        type: GameActivityType.bridgeUnclog,
        title: 'Destapa el puente',
        description: 'Saca la basura antes de que tape el puente.',
        instructions: 'Toca la basura antes de que llegue al puente.',
        config: _bridge(),
      ),
      GameActivity(
        id: 'GDR-desague',
        type: GameActivityType.hazardDrain,
        title: 'Antes de que llegue al río',
        description: 'Separa lo que baja por el desagüe.',
        config: _drain(),
      ),
      GameActivity(
        id: 'GDR-ribera',
        type: GameActivityType.riverbank,
        title: 'Ribera viva',
        description: 'Restaura la orilla.',
        config: _riverbank(),
      ),
    ],
  ),
]);

/// Toca, sin esperar a que todo se quede quieto: mientras el río corre,
/// siempre hay algo moviéndose.
Future<void> _tapNow(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pump();
}

Future<void> _seeResult(WidgetTester tester) async {
  await scrollAndTap(tester, find.text('Ver mi resultado →'));
  expect(find.text('¡Reto completado!'), findsOneWidget);
}

void main() {
  testWidgets('Destapa el puente: sin tiempo se completa sacando la basura', (
    tester,
  ) async {
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.game('GDR-puente'),
      games: _games(),
    );

    expect(find.text('Contrarreloj · 20 s'), findsOneWidget);
    expect(
      find.text('Fuente: periódico del taller · Puerta de la Ciudad (B2)'),
      findsOneWidget,
    );
    await _tapNow(tester, find.text('Sin tiempo'));
    expect(find.text('0 de 2 basuras'), findsOneWidget);

    // Sin tiempo el río va a la mitad (8 s hasta el puente): en 2 s la
    // primera funda ya bajó a la vista.
    await tester.pump(const Duration(seconds: 2));
    await _tapNow(tester, find.bySemanticsLabel('Funda').first);
    expect(find.textContaining('¡Basura fuera! Van 1 de 2.'), findsOneWidget);

    // El pez se deja pasar: tocarlo no cuenta como basura.
    await tester.pump(const Duration(seconds: 1));
    await _tapNow(tester, find.bySemanticsLabel('Pez').first);
    expect(find.textContaining('Pez: es parte del río'), findsOneWidget);
    expect(find.text('1 de 2 basuras'), findsOneWidget);

    var steps = 0;
    while (find.text('2 de 2 basuras').evaluate().isEmpty && steps++ < 40) {
      await tester.pump(const Duration(seconds: 1));
      final trash = find.bySemanticsLabel('Funda');
      if (trash.evaluate().isNotEmpty) await _tapNow(tester, trash.first);
    }
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Sacaste 2 basuras antes del puente.'),
      findsOneWidget,
    );
    await _seeResult(tester);
  });

  testWidgets('Destapa el puente: con el tapón lleno, el río se desborda', (
    tester,
  ) async {
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.game('GDR-puente'),
      games: _games(),
    );

    await _tapNow(tester, find.text('Contrarreloj · 20 s'));
    expect(find.bySemanticsLabel(RegExp('Tapón: 0 de 2')), findsOneWidget);

    // Sin tocar nada, la basura llega al puente y lo tapa.
    for (var second = 0; second < 8; second++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pumpAndSettle();
    expect(find.text('El río se desbordó'), findsOneWidget);
    expect(find.text('Ver mi resultado →'), findsNothing);

    await _tapNow(tester, find.text('Jugar sin tiempo'));
    expect(find.text('0 de 2 basuras'), findsOneWidget);
    // Se sale de la pantalla con el río corriendo: el reloj se cancela.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Destapa el puente con "reducir movimiento": avanza a saltos', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.game('GDR-puente'),
      games: _games(),
    );

    await _tapNow(tester, find.text('Sin tiempo'));
    expect(find.byType(AnimatedPositioned), findsNothing);
    final first = find.byKey(const ValueKey('bridge-item-0'));
    final start = tester.getTopLeft(first);

    // Quieto entre un salto y el siguiente…
    await tester.pump(const Duration(milliseconds: 900));
    expect(tester.getTopLeft(first), start);
    // …y al cumplirse el segundo, un salto hacia el puente, sin animación.
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getTopLeft(first).dy, greaterThan(start.dy));
    expect(find.byType(AnimatedPositioned), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'Antes de que llegue al río: explica, cita la fuente oficial y, con '
    'tiempo, lo que no se separa llega al río',
    (tester) async {
      await pumpGuardianesApp(
        tester,
        location: AppRoutes.game('GDR-desague'),
        games: _games(),
      );

      expect(find.text('Objeto 1 de 3'), findsOneWidget);
      expect(find.text('El agua del río está limpia'), findsOneWidget);
      await scrollAndTap(tester, find.text('Con tiempo · 10 s por objeto'));
      expect(find.text('Pilas recargables gastadas'), findsOneWidget);
      expect(find.text('Llega al río en 10 s'), findsOneWidget);

      // No se decide a tiempo: llega al río.
      for (var second = 0; second < 10; second++) {
        await tester.pump(const Duration(seconds: 1));
      }
      await tester.pumpAndSettle();
      expect(
        find.text('¡Llegó al río! Iba en «Aparte, a un punto de recolección».'),
        findsOneWidget,
      );
      expect(find.text('Agua del río: 1 objeto la ensució'), findsOneWidget);
      expect(
        find.text(
          'Fuente oficial: Ministerio del Ambiente · Acuerdo 022 de 2013',
        ),
        findsOneWidget,
      );
      expect(find.text('Ver la fuente →'), findsOneWidget);

      await scrollAndTap(tester, find.text('Siguiente objeto →'));
      expect(find.text('Objeto 2 de 3'), findsOneWidget);
      await scrollAndTap(
        tester,
        find.text('Aparte, a un punto de recolección'),
      );
      expect(
        find.text(
          'Elegiste «Aparte, a un punto de recolección», pero va en '
          '«Orgánico».',
        ),
        findsOneWidget,
      );
      expect(
        find.text('Fuente: periódico del taller · Capulí I (A2)'),
        findsOneWidget,
      );
      expect(find.text('Ver la fuente →'), findsNothing);

      await scrollAndTap(tester, find.text('Siguiente objeto →'));
      await scrollAndTap(
        tester,
        find.text('Aparte, a un punto de recolección'),
      );
      expect(
        find.text('¡Bien separado! Va en «Aparte, a un punto de recolección».'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Separaste bien 1 de 3 objetos.'),
        findsOneWidget,
      );
      await _seeResult(tester);
    },
  );

  testWidgets('Antes de que llegue al río: sin tiempo, el objeto espera', (
    tester,
  ) async {
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.game('GDR-desague'),
      games: _games(),
    );

    await scrollAndTap(tester, find.text('Sin tiempo'));
    await tester.pump(const Duration(minutes: 1));
    expect(find.textContaining('Llega al río en'), findsNothing);
    expect(find.text('Orgánico'), findsOneWidget);
  });

  testWidgets(
    'Ribera viva: lo que daña la orilla se descarta y lo nativo la restaura',
    (tester) async {
      await pumpGuardianesApp(
        tester,
        location: AppRoutes.game('GDR-ribera'),
        games: _games(),
      );

      expect(find.text('0 de 2 tramos restaurados'), findsOneWidget);
      expect(
        find.text('La orilla se desmorona junto al sendero.'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('Tramo 1, Capulí I: el que estás restaurando'),
        findsOneWidget,
      );

      await scrollAndTap(tester, find.text('Rellenar con escombros'));
      expect(
        find.text(
          '«Rellenar con escombros» daña la orilla. Prueba otra opción.',
        ),
        findsOneWidget,
      );
      expect(find.text('Por qué: Rellenar con escombros.'), findsOneWidget);
      expect(
        find.text('Fuente: periódico del taller · Capulí I (A2)'),
        findsOneWidget,
      );
      expect(find.text('Rellenar con escombros · Descartada'), findsOneWidget);

      await scrollAndTap(tester, find.text('Sembrar sauces y faiques'));
      expect(find.text('¡Tramo restaurado! Volvió el mirlo.'), findsOneWidget);
      expect(find.text('1 de 2 tramos restaurados'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Tramo 1, Capulí I: restaurado. Volvió el mirlo'),
        findsOneWidget,
      );

      await scrollAndTap(tester, find.text('Siguiente tramo →'));
      await scrollAndTap(tester, find.text('Sembrar guayacanes y cedros'));
      expect(
        find.textContaining(
          'Restauraste los 2 tramos de la ribera. Descartaste 1 opción que '
          'la dañaba.',
        ),
        findsOneWidget,
      );
      await _seeResult(tester);
    },
  );
}
