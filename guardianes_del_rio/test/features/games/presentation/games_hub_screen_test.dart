import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/entities/zone.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';
import 'package:guardianes_del_rio/features/games/domain/entities/game.dart';
import 'package:guardianes_del_rio/features/games/presentation/widgets/game_card.dart';

import '../../../helpers/fake_game_repository.dart';
import '../../../helpers/pump_app.dart';

void main() {
  testWidgets('muestra las actividades por zona, sin zonas vacías', (
    tester,
  ) async {
    await pumpGuardianesApp(tester, location: AppRoutes.play);

    expect(find.text('Zona Sur'), findsOneWidget);
    expect(find.text('Zona Centro'), findsNothing);
    expect(find.text('2 juegos'), findsOneWidget);
    await scrollTo(tester, find.text('Zona Norte'));
    expect(find.text('3 juegos'), findsOneWidget);
  });

  testWidgets('no ofrece las piezas de lectura ni los temas sensibles', (
    tester,
  ) async {
    await pumpGuardianesApp(tester, location: AppRoutes.play);

    expect(find.text('Chiste'), findsNothing);
    expect(find.text('Relatos nocturnos'), findsNothing);
    expect(find.text('Lo que el río se llevó'), findsNothing);
  });

  testWidgets('los minijuegos no disponibles dicen "Próximamente"', (
    tester,
  ) async {
    await pumpGuardianesApp(tester, location: AppRoutes.play);

    await scrollTo(tester, find.text('Une con líneas'));

    final cards = find.byType(ComingSoonGameCard);
    expect(cards, findsNWidgets(3));
    expect(
      find.descendant(of: cards, matching: find.text('Próximamente')),
      findsNWidgets(3),
    );
    expect(
      find.descendant(of: cards, matching: find.text('Jugar →')),
      findsNothing,
    );
  });

  testWidgets('los minijuegos se muestran de dos en dos', (tester) async {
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

    double top(String title) => tester.getTopLeft(find.text(title)).dy;
    expect(top('dos'), top('uno'));
    await scrollTo(tester, find.text('tres'));
    expect(top('tres'), greaterThan(top('uno')));
  });

  testWidgets('las trivias se ofrecen para jugar', (tester) async {
    await pumpGuardianesApp(tester, location: AppRoutes.play);

    final cards = find.byType(PlayableGameCard);
    expect(
      find.descendant(of: cards.first, matching: find.text('Jugar →')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: cards.first, matching: find.text('Próximamente')),
      findsNothing,
    );
  });

  testWidgets('la trivia abre su ruta y el minijuego la suya', (tester) async {
    final app = await pumpGuardianesApp(tester, location: AppRoutes.play);

    await scrollAndTap(tester, find.text('Trivia del río Malacatos'));
    expect(app.location, AppRoutes.trivia('leccion-malacatos-1'));

    await tester.tap(find.text('← Zona de juegos'));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Crucigrama ecológico'));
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
