import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/entities/zone.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';
import 'package:guardianes_del_rio/core/widgets/gdr_button.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/game.dart';
import 'package:guardianes_del_rio/features/games/presentation/widgets/game_card.dart';

import '../../../helpers/fake_game_repository.dart';
import '../../../helpers/pump_app.dart';

void main() {
  testWidgets('destaca «¿Esto se reporta?» y lo abre', (tester) async {
    final app = await pumpGuardianesApp(tester, location: AppRoutes.play);

    expect(find.text('Retos'), findsWidgets);
    final hero = find.byType(FeaturedGameCard);
    expect(hero, findsOneWidget);
    for (final text in [
      'RETO DESTACADO',
      '¿Esto se reporta?',
      '+30 Gotas XP',
    ]) {
      expect(
        find.descendant(of: hero, matching: find.text(text)),
        findsOneWidget,
        reason: text,
      );
    }

    await scrollAndTap(
      tester,
      find.descendant(of: hero, matching: find.byType(GdrButton)),
    );
    expect(app.location, AppRoutes.game('GDR-reportar'));
  });

  testWidgets('muestra las métricas del jugador', (tester) async {
    await pumpGuardianesApp(tester, location: AppRoutes.play);

    expect(find.text('retos terminados'), findsOneWidget);
    expect(find.text('Gotas XP'), findsWidgets);
  });

  testWidgets('los retos del río van antes que los del periódico', (
    tester,
  ) async {
    await pumpGuardianesApp(tester, location: AppRoutes.play);

    await scrollTo(tester, find.text('Retos del río'));
    expect(find.text('3 retos'), findsOneWidget);
    await scrollTo(tester, find.text('Del periódico: Zona Sur'));
    expect(find.text('Del periódico: Zona Centro'), findsNothing);
    await scrollTo(tester, find.text('Del periódico: Zona Norte'));
    expect(find.text('2 retos'), findsWidgets);
    expect(
      tester.getTopLeft(find.text('Retos del río')).dy,
      lessThan(tester.getTopLeft(find.text('Del periódico: Zona Norte')).dy),
    );
  });

  testWidgets('no ofrece lectura, temas sensibles ni lo que no se juega', (
    tester,
  ) async {
    await pumpGuardianesApp(tester, location: AppRoutes.play);

    expect(find.text('Chiste'), findsNothing);
    expect(find.text('Relatos nocturnos'), findsNothing);
    expect(find.text('Lo que el río se llevó'), findsNothing);
    expect(find.text('Palabras del río Zamora.'), findsNothing);
    expect(find.text('Próximamente'), findsNothing);
  });

  testWidgets('cada tarjeta dice su dificultad y su recompensa', (
    tester,
  ) async {
    await pumpGuardianesApp(tester, location: AppRoutes.play);

    final wordSearch = find.ancestor(
      of: find.text('Palabras de la Zona Sur.'),
      matching: find.byType(PlayableGameCard),
    );
    await scrollTo(tester, wordSearch);
    expect(
      find.descendant(of: wordSearch, matching: find.text('Media')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: wordSearch, matching: find.text('+30 Gotas XP')),
      findsOneWidget,
    );
    final trivia = find.ancestor(
      of: find.text('Trivia del río Malacatos'),
      matching: find.byType(PlayableGameCard),
    );
    expect(
      find.descendant(of: trivia, matching: find.text('+20 Gotas XP')),
      findsOneWidget,
      reason: 'La trivia vale lo de quiz_completed',
    );
  });

  testWidgets('los retos se muestran de dos en dos', (tester) async {
    GameActivity crossword(String id) => GameActivity(
      id: 'A5-$id',
      type: GameActivityType.crossword,
      title: id,
      config: sampleCrossword(),
    );
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.play,
      games: FakeGameRepository([
        Game(
          id: 'A5',
          zone: Zone.south,
          title: 'Zona Sur',
          activities: [crossword('uno'), crossword('dos'), crossword('tres')],
        ),
      ]),
    );

    await scrollTo(tester, find.text('uno'));
    double top(String title) => tester.getTopLeft(find.text(title)).dy;
    expect(top('dos'), top('uno'));
    await scrollTo(tester, find.text('tres'));
    expect(top('tres'), greaterThan(top('uno')));
  });

  testWidgets('la trivia abre su ruta y el reto la suya', (tester) async {
    final app = await pumpGuardianesApp(tester, location: AppRoutes.play);

    await scrollAndTap(tester, find.text('Trivia del río Malacatos'));
    expect(app.location, AppRoutes.trivia('leccion-malacatos-1'));

    await tester.tap(find.text('← Retos'));
    await tester.pumpAndSettle();
    await scrollAndTap(tester, find.text('Crucigrama ecológico'));
    expect(app.location, AppRoutes.game('C7-crossword'));
  });

  testWidgets('sin retos invita a volver más tarde', (tester) async {
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.play,
      games: FakeGameRepository([sampleGames()[1]]),
    );

    expect(find.text('Pronto habrá retos nuevos'), findsOneWidget);
  });
}
