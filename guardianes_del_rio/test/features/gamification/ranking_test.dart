import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/data/progress/simulated_progress_repository.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';
import 'package:guardianes_del_rio/features/gamification/data/repositories/sample_ranking_repository.dart';
import 'package:guardianes_del_rio/features/gamification/domain/entities/ranking.dart';

import '../../helpers/fake_session.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/pump_app.dart';

void main() {
  test('ordena por Gotas XP y los empates comparten puesto', () {
    final ranking = Ranking.rank([
      (alias: 'B', points: 50, isCurrentPlayer: false),
      (alias: 'A', points: 90, isCurrentPlayer: false),
      (alias: 'C', points: 50, isCurrentPlayer: true),
    ], isSample: false);

    expect(ranking.entries.map((entry) => (entry.alias, entry.position)), [
      ('A', 1),
      ('B', 2),
      ('C', 2),
    ]);
    expect(ranking.currentPlayer?.alias, 'C');
  });

  test(
    'el ranking de muestra incluye al jugador con sus puntos reales',
    () async {
      final ranking = await SampleRankingRepository(
        loadRules: () async => mvpProgressRules(),
        events: SimulatedProgressRepository(
          loadRules: () async => mvpProgressRules(),
          store: InMemoryProgressStore(),
        ),
        session: const FakeSession(alias: 'Anónimo'),
      ).getRanking();

      expect(ranking.isSample, isTrue);
      expect(ranking.entries, hasLength(3));
      expect(ranking.currentPlayer?.points, 0);
      expect(ranking.currentPlayer?.position, 3);
    },
  );

  testWidgets('la pantalla resalta al jugador y explica la privacidad', (
    tester,
  ) async {
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.ranking,
      rules: mvpProgressRules(),
    );

    expect(find.text('#3'), findsOneWidget);
    expect(find.text('Tú'), findsOneWidget);
    await scrollTo(tester, find.textContaining('Vista de ejemplo'));
    expect(find.textContaining('Nunca tu nombre'), findsOneWidget);
  });
}
