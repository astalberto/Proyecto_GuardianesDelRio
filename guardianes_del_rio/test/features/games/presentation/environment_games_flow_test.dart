import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/game.dart';

import '../../../helpers/fake_game_repository.dart';
import '../../../helpers/pump_app.dart';

// Los retos de ADR-0038 de punta a punta, a 360 de ancho y con el texto al
// 130 % (pumpGuardianesApp).

BridgeConfig _bridge() => BridgeConfig(
  items: const [
    RiverItem(name: 'Funda', isTrash: true, iconName: 'bag'),
    RiverItem(name: 'Pez', isTrash: false, iconName: 'fish'),
    RiverItem(name: 'Llanta', isTrash: true, iconName: 'tire'),
    RiverItem(name: 'Hoja', isTrash: false, iconName: 'leaf'),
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
        description: 'Destapa los tres arcos.',
        instructions: 'Arrastra la basura al contenedor.',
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

Future<void> _seeResult(WidgetTester tester) async {
  await scrollAndTap(tester, find.text('Ver mi resultado →'));
  expect(find.text('¡Reto completado!'), findsOneWidget);
}

Finder _arch(int arch) => find.byKey(ValueKey('bridge-arch-$arch'));
Finder _target(String name) => find.byKey(ValueKey('bridge-target-$name'));

/// Arrastra lo de encima del arco hasta un sitio, como con el dedo.
Future<void> _drag(WidgetTester tester, int arch, String target) async {
  // El tablero entero a la vista: se arrastra sin desplazar la pantalla.
  await Scrollable.ensureVisible(
    tester.element(_target(target)),
    alignment: 0.95,
  );
  await tester.pumpAndSettle();
  final gesture = await tester.startGesture(tester.getCenter(_arch(arch)));
  final before = tester.getTopLeft(_target(target));
  await gesture.moveBy(const Offset(0, 30));
  await tester.pump();
  await gesture.moveTo(tester.getCenter(_target(target)));
  await tester.pump();
  // Se movió el objeto, no la pantalla.
  expect(tester.getTopLeft(_target(target)), before);
  await gesture.up();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Destapa el puente: se completa arrastrando, sin reloj', (
    tester,
  ) async {
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.game('GDR-puente'),
      games: _games(),
    );

    expect(find.text('0 de 3 arcos libres'), findsOneWidget);
    expect(find.textContaining('Contrarreloj'), findsNothing);
    expect(
      find.text('Fuente: periódico del taller · Puerta de la Ciudad (B2)'),
      findsOneWidget,
    );

    // En el sitio equivocado vuelve al arco, con su explicación.
    await _drag(tester, 0, 'downstream');
    expect(find.textContaining('Funda: es basura.'), findsOneWidget);
    await _drag(tester, 1, 'container');
    expect(find.textContaining('Pez: es parte del río.'), findsOneWidget);
    expect(find.text('0 de 3 arcos libres'), findsOneWidget);

    await _drag(tester, 0, 'container');
    expect(find.textContaining('Funda: al contenedor.'), findsOneWidget);
    await _drag(tester, 0, 'downstream');
    expect(find.textContaining('¡Arco libre!'), findsOneWidget);
    expect(find.text('1 de 3 arcos libres'), findsOneWidget);

    await _drag(tester, 1, 'downstream');
    await _drag(tester, 2, 'container');
    expect(find.textContaining('Los 3 arcos están libres'), findsOneWidget);
    await _seeResult(tester);
  });

  testWidgets('Destapa el puente: también se juega tocando, sin arrastrar', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.game('GDR-puente'),
      games: _games(),
    );

    await scrollAndTap(tester, _arch(0));
    expect(find.text('Funda: ¿a dónde va?'), findsOneWidget);
    expect(find.bySemanticsLabel('Funda, arco 1, elegido'), findsOneWidget);
    await scrollAndTap(tester, _target('container'));
    expect(find.textContaining('Funda: al contenedor.'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp(r'^Contenedor\. La basura\. Van 1')),
      findsOneWidget,
    );

    // Tocar dos veces lo mismo lo suelta sin moverlo.
    await scrollAndTap(tester, _arch(1));
    await scrollAndTap(tester, _arch(1));
    expect(find.textContaining('¿a dónde va?'), findsNothing);
    semantics.dispose();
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
