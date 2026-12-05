import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/core_providers.dart';
import 'package:guardianes_del_rio/core/domain/entities/player_progress.dart';
import 'package:guardianes_del_rio/core/domain/repositories/river_repository.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';
import 'package:guardianes_del_rio/core/widgets/content_photo_view.dart';
import 'package:guardianes_del_rio/core/widgets/map/river_map.dart';
import 'package:guardianes_del_rio/core/widgets/map/schematic_river_map.dart';
import 'package:guardianes_del_rio/features/home/domain/get_home_content_usecase.dart';
import 'package:guardianes_del_rio/features/home/presentation/screens/home_screen.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fixtures.dart';
import '../../helpers/pump_app.dart';

class _MockRiverRepository extends Mock implements RiverRepository {}

PlayerProgress _noProgress() => PlayerProgress(
  totalPoints: 0,
  level: const PlayerLevel(number: 1, name: 'Arcilla', minPoints: 0),
  streakDays: 0,
  lessonsCompleted: 0,
  quizzesCompleted: 0,
  gamesCompleted: 0,
  missionsCompleted: 0,
  badges: const [],
  missions: const [],
);

Future<void> _scrollAndTap(WidgetTester tester, Finder finder) async {
  await scrollTo(tester, finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  group('GetHomeContentUseCase', () {
    GetHomeContentUseCase onDate(DateTime date, [RiverRepository? rivers]) =>
        GetHomeContentUseCase(
          rivers ?? FakeRiverRepository(),
          clock: () => date,
        );

    test('el río destacado cambia cada día y vuelve a empezar', () async {
      Future<String> featuredOn(DateTime date) async =>
          (await onDate(date)()).featuredRiver.id;

      expect(await featuredOn(DateTime(2026)), 'malacatos');
      expect(await featuredOn(DateTime(2026, 1, 2)), 'zamora');
      expect(await featuredOn(DateTime(2026, 1, 3)), 'malacatos');
    });

    test('cuenta los sectores y las especies del río destacado', () async {
      final content = await onDate(DateTime(2026))();

      expect(content.rivers, hasLength(2));
      expect(content.sectors, hasLength(2));
      expect(content.featuredSectorCount, 1);
      expect(content.featuredSpeciesCount, 1);
    });

    test('sin ríos cargados lanza NotFoundFailure', () async {
      final rivers = _MockRiverRepository();
      when(rivers.getRivers).thenAnswer((_) async => []);

      await expectLater(
        onDate(DateTime(2026), rivers)(),
        throwsA(isA<NotFoundFailure>()),
      );
    });

    test('propaga el Failure del catálogo', () async {
      final rivers = _MockRiverRepository();
      when(rivers.getRivers)
          .thenAnswer((_) => Future.error(const NetworkFailure()));

      await expectLater(
        onDate(DateTime(2026), rivers)(),
        throwsA(isA<NetworkFailure>()),
      );
    });
  });

  group('HomeScreen', () {
    testWidgets('la misión del día lleva a las misiones, en Retos', (
      tester,
    ) async {
      final app = await pumpGuardianesApp(
        tester,
        location: AppRoutes.home,
        rules: mvpProgressRules(),
      );
      expect(find.text('¡Hola, Anónimo!'), findsOneWidget);
      expect(find.textContaining('Gotas XP'), findsWidgets);
      // Lo que ya está en la barra no se repite (ADR-0036).
      expect(find.text('Mapa de Loja'), findsNothing);
      expect(find.text('Ir a los retos →'), findsNothing);

      await scrollTo(tester, find.textContaining('Misión del día'));
      await _scrollAndTap(tester, find.text('Ver misiones'));
      expect(app.location, AppRoutes.missions);
    });

    testWidgets('"Mis reportes", el río destacado y Lecciones abren sus '
        'pantallas', (tester) async {
      final app = await pumpGuardianesApp(tester, location: AppRoutes.home);

      // Sin reportes, la tarjeta invita a hacer el primero.
      await _scrollAndTap(tester, find.text('¿Viste algo en el río?'));
      expect(app.location, AppRoutes.newReport);

      app.router.go(AppRoutes.home);
      await tester.pumpAndSettle();
      await scrollTo(tester, find.text('Conocer este río →'));
      await _scrollAndTap(tester, find.text('Conocer este río →'));
      expect(app.location, startsWith('/mapa/cuenca/'));

      app.router.go(AppRoutes.home);
      await tester.pumpAndSettle();
      await scrollTo(tester, find.text('Lecciones'));
      await _scrollAndTap(tester, find.text('Lecciones'));
      expect(app.location, AppRoutes.explore);
    });

    testWidgets('el río destacado muestra su primera foto con el crédito', (
      tester,
    ) async {
      await pumpGuardianesApp(
        tester,
        location: AppRoutes.home,
        rivers: FakeRiverRepository(
          rivers: [
            testRiver(
              'malacatos',
              'Río Malacatos',
              photos: [
                testPhoto(),
                testPhoto(n: 2, author: 'Otra persona'),
              ],
            ),
          ],
        ),
      );

      final credit = find.text('Foto: Martín Vasco · CC BY-SA 4.0');
      await scrollTo(tester, credit);
      expect(credit, findsOneWidget);
      expect(find.textContaining('Otra persona'), findsNothing);
    });

    testWidgets('sin fotos, el río destacado se queda sin imagen', (
      tester,
    ) async {
      await pumpGuardianesApp(tester, location: AppRoutes.home);

      await scrollTo(tester, find.text('Conocer este río →'));
      expect(find.byType(ContentPhotoView), findsNothing);
    });

    testWidgets('si falla el catálogo, explica y deja reintentar', (
      tester,
    ) async {
      final rivers = _MockRiverRepository();
      final catalog = FakeRiverRepository();
      when(rivers.getRivers)
          .thenAnswer((_) => Future.error(const NetworkFailure()));
      await pumpScreen(
        tester,
        const HomeScreen(),
        overrides: [
          riverRepositoryProvider.overrideWithValue(rivers),
          playerProgressProvider.overrideWith(
            (ref) => Stream.value(_noProgress()),
          ),
          riverMapBuilderProvider.overrideWithValue(
            (RiverMapProps props) => SchematicRiverMap(props: props),
          ),
        ],
      );
      expect(find.text('Parece que no hay conexión'), findsOneWidget);

      when(rivers.getRivers).thenAnswer((_) => catalog.getRivers());
      when(rivers.getSectors).thenAnswer((_) => catalog.getSectors());
      await tester.tap(find.text('Intentar otra vez'));
      await tester.pumpAndSettle();

      expect(find.text('¡Hola, Anónimo!'), findsOneWidget);
    });
  });
}
