import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/entities/zone.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';
import 'package:guardianes_del_rio/core/widgets/gdr_button.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/game.dart';
import 'package:guardianes_del_rio/features/games/presentation/widgets/game_card.dart';

import '../../../helpers/fake_game_repository.dart';
import '../../../helpers/pump_app.dart';

void main() {
  testWidgets('destaca el Limpiador de Ríos y lo abre', (tester) async {
    final app = await pumpGuardianesApp(tester, location: AppRoutes.play);

    final hero = find.byType(FeaturedGameCard);
    expect(hero, findsOneWidget);
    expect(
      find.descendant(of: hero, matching: find.text('Limpiador de Ríos')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: hero, matching: find.text('+30 Gotas XP')),
      findsOneWidget,
    );

    await scrollAndTap(
      tester,
      find.descendant(of: hero, matching: find.byType(GdrButton)),
    );
    expect(app.location, AppRoutes.game('GDR-limpiador'));
  });

  testWidgets('muestra las métricas del jugador', (tester) async {
    await pumpGuardianesApp(tester, location: AppRoutes.play);

    expect(find.text('juegos terminados'), findsOneWidget);
    expect(find.text('Gotas XP'), findsWidgets);
  });

  testWidgets('muestra las actividades por zona, sin zonas vacías', (
    tester,
  ) async {
    await pumpGuardianesApp(tester, location: AppRoutes.play);

    await scrollTo(tester, find.text('Zona Sur'));
    expect(find.text('Zona Centro'), findsNothing);
    expect(find.text('4 juegos'), findsWidgets);
    await scrollTo(tester, find.text('Zona Norte'));
    expect(find.text('Zona Norte'), findsOneWidget);
  });

  testWidgets('no ofrece las piezas de lectura ni los temas sensibles', (
    tester,
  ) async {
    await pumpGuardianesApp(tester, location: AppRoutes.play);

    expect(find.text('Chiste'), findsNothing);
    expect(find.text('Relatos nocturnos'), findsNothing);
    expect(find.text('Lo que el río se llevó'), findsNothing);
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

  testWidgets('lo que no tiene adaptación dice "Próximamente"', (tester) async {
    await pumpGuardianesApp(tester, location: AppRoutes.play);

    await scrollTo(tester, find.text('Reto visual'));

    final cards = find.byType(ComingSoonGameCard);
    expect(cards, findsOneWidget);
    expect(
      find.descendant(of: cards, matching: find.text('Próximamente')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: cards, matching: find.text('Jugar →')),
      findsNothing,
    );
  });

  testWidgets('los juegos se muestran de dos en dos', (tester) async {
    GameActivity minigame(String id) =>
        GameActivity(id: 'A5-$id', type: GameActivityType.maze, title: id);
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.play,
      games: FakeGameRepository([
        Game(
          id: 'A5',
          zone: Zone.south,
          title: 'Zona Sur',
          activities: [minigame('uno'), minigame('dos'), minigame('tres')],
        ),
      ]),
    );

    await scrollTo(tester, find.text('uno'));
    double top(String title) => tester.getTopLeft(find.text(title)).dy;
    expect(top('dos'), top('uno'));
    await scrollTo(tester, find.text('tres'));
    expect(top('tres'), greaterThan(top('uno')));
  });

  testWidgets('la trivia abre su ruta y el minijuego la suya', (tester) async {
    final app = await pumpGuardianesApp(tester, location: AppRoutes.play);

    await scrollAndTap(tester, find.text('Trivia del río Malacatos'));
    expect(app.location, AppRoutes.trivia('leccion-malacatos-1'));

    await tester.tap(find.text('← Zona de juegos'));
    await tester.pumpAndSettle();
    await scrollAndTap(tester, find.text('Crucigrama ecológico'));
    expect(app.location, AppRoutes.game('C7-crossword'));
  });

  testWidgets('sin juegos invita a volver más tarde', (tester) async {
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.play,
      games: FakeGameRepository([sampleGames()[1]]),
    );

    expect(find.text('Pronto habrá juegos nuevos'), findsOneWidget);
  });
}
