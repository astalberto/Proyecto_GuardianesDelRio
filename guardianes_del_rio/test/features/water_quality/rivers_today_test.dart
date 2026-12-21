import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/entities/flood_alert.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';
import 'package:guardianes_del_rio/features/water_quality/domain/usecases/watch_river_flows_usecase.dart';
import 'package:guardianes_del_rio/features/water_quality/domain/usecases/watch_rivers_today_usecase.dart';
import 'package:guardianes_del_rio/features/water_quality/presentation/widgets/rivers_today_card.dart';

import '../../helpers/fake_river_flow_repository.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/pump_app.dart';

/// [text] dentro de "Los ríos hoy" (el río destacado de Inicio también dice
/// el nombre de un río).
Finder _inCard(String text) => find.descendant(
  of: find.byType(RiversTodayCard),
  matching: find.text(text, findRichText: true),
);

/// Un pronóstico que pasa el nivel de alerta del tramo de prueba.
List<double> get _flood => const [12, 18, 26, 34, 28, 20];

void main() {
  group('WatchRiversTodayUseCase', () {
    test('cada río en su orden, con el tramo que más preocupa', () async {
      final now = DateTime.now().subtract(const Duration(hours: 1));
      final rivers = FakeRiverRepository();
      final useCase = WatchRiversTodayUseCase(
        rivers,
        WatchRiverFlowsUseCase(
          FakeRiverFlowRepository([
            testForecast(
              id: 'zamora-norte',
              riverId: 'zamora',
              from: now,
              flows: _flood,
            ),
            testForecast(
              id: 'zamora-centro',
              riverId: 'zamora',
              from: now,
              flows: const [1, 1, 1, 1],
            ),
          ]),
          rivers,
        ),
      );

      final [malacatos, zamora] = await useCase().first;

      expect(malacatos.river.id, 'malacatos');
      expect(
        malacatos.overview,
        isNull,
        reason: 'Sin tramos, el río sigue en la lista, sin caudal',
      );
      expect(zamora.river.id, 'zamora');
      expect(zamora.overview?.lead.reach.id, 'zamora-norte');
      expect(zamora.overview?.level, FloodLevel.warning);
    });

    test('propaga el error del caudal', () async {
      final rivers = FakeRiverRepository();
      final useCase = WatchRiversTodayUseCase(
        rivers,
        WatchRiverFlowsUseCase(
          FakeRiverFlowRepository(null, const NetworkFailure()),
          rivers,
        ),
      );

      await expectLater(useCase(), emitsError(isA<NetworkFailure>()));
    });
  });

  group('Los ríos hoy, en Inicio', () {
    testWidgets('dice el caudal y el peligro de cada río y abre su Eco-Datos', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final app = await pumpGuardianesApp(tester, location: AppRoutes.home);

      await scrollTo(tester, find.byType(RiversTodayCard));
      expect(_inCard('Los ríos hoy'), findsOneWidget);
      expect(_inCard('Estimado'), findsOneWidget);
      expect(
        _inCard('0.9 m³/s  ·  Sin crecida prevista'),
        findsOneWidget,
        reason: 'El peligro siempre en palabras (§12)',
      );
      // El río sin pronóstico lo dice, no inventa un caudal.
      expect(_inCard('Sin caudal por ahora'), findsOneWidget);
      // El lector de pantalla no lee "m³/s".
      expect(
        find.bySemanticsLabel(
          'Río Malacatos. Caudal estimado ahora: 0.9 metros cúbicos por '
          'segundo. Sin crecida prevista',
        ),
        findsOneWidget,
      );

      await scrollAndTap(tester, _inCard('Río Zamora'));
      expect(app.location, AppRoutes.waterQuality);
      expect(app.router.state.uri.queryParameters['rio'], 'zamora');
      semantics.dispose();
    });

    testWidgets('con una crecida en el pronóstico, dice "Peligro alto"', (
      tester,
    ) async {
      await pumpGuardianesApp(
        tester,
        location: AppRoutes.home,
        flows: FakeRiverFlowRepository([
          testForecast(
            from: DateTime.now().subtract(const Duration(hours: 1)),
            flows: _flood,
          ),
        ]),
      );

      await scrollTo(tester, find.byType(RiversTodayCard));
      expect(
        find.descendant(
          of: find.byType(RiversTodayCard),
          matching: find.textContaining('Peligro alto', findRichText: true),
        ),
        findsOneWidget,
      );
    });

    testWidgets('sin conexión lo dice y deja reintentar', (tester) async {
      final flows = FakeRiverFlowRepository(null, const NetworkFailure());
      await pumpGuardianesApp(tester, location: AppRoutes.home, flows: flows);

      await scrollTo(tester, find.byType(RiversTodayCard));
      expect(_inCard('No pudimos calcular el caudal ahora'), findsOneWidget);

      flows.failure = null;
      await scrollAndTap(tester, _inCard('Intentar otra vez'));
      expect(_inCard('0.9 m³/s  ·  Sin crecida prevista'), findsOneWidget);
      // El resto de Inicio no se trabó.
      await scrollTo(tester, find.text('Sigue aprendiendo'));
    });
  });
}
