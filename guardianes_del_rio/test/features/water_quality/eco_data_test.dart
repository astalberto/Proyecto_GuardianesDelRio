import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/widgets/flood_alert_widgets.dart';
import 'package:guardianes_del_rio/core/domain/entities/river.dart';
import 'package:guardianes_del_rio/core/domain/entities/sector.dart';
import 'package:guardianes_del_rio/core/domain/entities/zone.dart';
import 'package:guardianes_del_rio/core/domain/repositories/river_repository.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';
import 'package:guardianes_del_rio/features/water_quality/domain/entities/river_eco_data.dart';
import 'package:guardianes_del_rio/features/water_quality/domain/usecases/get_eco_data_usecase.dart';
import 'package:guardianes_del_rio/features/water_quality/presentation/widgets/danger_scale.dart';
import 'package:guardianes_del_rio/features/water_quality/presentation/widgets/river_carousel.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fake_river_flow_repository.dart';
import '../../helpers/pump_app.dart';

class _MockRivers extends Mock implements RiverRepository {}

Sector _sector(
  String id,
  Set<SectorTopic> topics, {
  bool sewerage = true,
  WaterTreatment? treatment,
}) => Sector(
  id: id,
  zone: Zone.north,
  order: 1,
  name: 'Sector $id',
  shortName: id,
  headline: '',
  riverIds: const ['zamora'],
  location: const GeoPoint(lat: -3.98, lng: -79.2),
  topics: topics,
  summary: '',
  funFact: '',
  careTip: '',
  coverage: {BasicService.sewerage: sewerage},
  species: const [
    SectorSpecies(commonName: 'Aliso', kind: SpeciesKind.flora),
    SectorSpecies(commonName: 'Sauce', kind: SpeciesKind.flora),
  ],
  waterTreatment: treatment,
);

final _zamora = River(
  id: 'zamora',
  order: 1,
  name: 'Río Zamora',
  shortName: 'Zamora',
  summary: '',
  funFact: '',
  careTip: 'No botes basura.',
  moreInfo: '',
  course: const [],
);

/// [text] dentro de una tarjeta del carrusel (el nombre del río también está
/// en el detalle, y el carrusel guarda una copia invisible para medirse).
Finder _inCarousel(String text) => find.descendant(
  of: find.byType(PageView),
  matching: find.text(text, findRichText: true),
);

/// Toca la tarjeta que asoma a la derecha del carrusel.
Future<void> _tapNextCard(WidgetTester tester) async {
  final pages = tester.getRect(find.byType(PageView));
  await tester.tapAt(Offset(pages.right - 12, pages.center.dy));
  await tester.pumpAndSettle();
}

/// Sube por la lista hasta que [finder] se construya otra vez.
Future<void> _scrollBack(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    -150,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

void main() {
  test(
    'cuenta lo que documentan los sectores, sin inventar mediciones',
    () async {
      final rivers = _MockRivers();
      when(() => rivers.getRivers()).thenAnswer((_) async => [_zamora]);
      when(() => rivers.getSectors(riverId: 'zamora')).thenAnswer(
        (_) async => [
          _sector('C1', {SectorTopic.flood, SectorTopic.pollution}),
          _sector(
            'C6',
            {SectorTopic.pollution},
            sewerage: false,
            treatment: const WaterTreatment(treatedPct: 40, untreatedPct: 60),
          ),
          _sector('C2', {SectorTopic.landslide}),
        ],
      );

      final [data] = await GetEcoDataUseCase(rivers)();

      expect(data.sectorCount, 3);
      expect(data.pollutionSectors, 2);
      expect(data.floodSectors, 1);
      expect(data.landslideSectors, 1);
      expect(data.sewerageSectors, 2);
      expect(data.speciesCount, 2, reason: 'La misma especie cuenta una vez');
      expect(data.waterTreatment?.value.treatedPct, 40);
      expect(data.waterTreatment?.sectorName, 'Sector C6');
      expect(data.status, EcoStatus.needsCare, reason: '2 de 3 sectores');
    },
  );

  test('el estado editorial sigue la regla que muestra la pantalla', () {
    RiverEcoData withPollution(int sectors) => RiverEcoData(
      river: _zamora,
      sectorCount: 4,
      pollutionSectors: sectors,
      floodSectors: 0,
      landslideSectors: 0,
      sewerageSectors: 4,
      speciesCount: 0,
    );

    expect(withPollution(0).status, EcoStatus.stable);
    expect(withPollution(1).status, EcoStatus.watch);
    expect(withPollution(2).status, EcoStatus.needsCare);
  });

  test('propaga el Failure del catálogo', () async {
    final rivers = _MockRivers();
    when(() => rivers.getRivers())
        .thenAnswer((_) => Future.error(const NetworkFailure()));

    await expectLater(
      GetEcoDataUseCase(rivers)(),
      throwsA(isA<NetworkFailure>()),
    );
  });

  testWidgets('Eco-Datos dice su fuente y cambia de río con el carrusel', (
    tester,
  ) async {
    await pumpGuardianesApp(tester, location: AppRoutes.waterQuality);

    // Un día tranquilo empieza por los ríos (ADR-0041).
    expect(find.text('Cómo están los ríos'), findsOneWidget);
    // Un río por tarjeta, con su caudal de ahora (ADR-0040).
    await scrollTo(tester, find.byType(RiverCarousel));
    expect(_inCarousel('Río Malacatos'), findsOneWidget);
    expect(_inCarousel('0.9 m³/s'), findsOneWidget);
    // Las pruebas usan dos ríos.
    await scrollTo(tester, find.text('1 de 2'));
    // Una cosa a la vez (E-13): empieza por el caudal; las alertas y el
    // periódico esperan en sus pestañas.
    await scrollTo(tester, find.text('Río Malacatos (centro)'));
    expect(find.byType(DangerScale), findsOneWidget);
    expect(find.text('Sin alertas en los últimos 7 días'), findsNothing);
    expect(find.text('Dato editorial'), findsNothing);
    // Siempre como estimación (ADR-0039).
    await scrollTo(tester, find.textContaining('No es un sensor ni un dato'));
    // Los sensores son de la UNL: la app no muestra sus lecturas (D5). Va
    // plegado debajo del caudal.
    await scrollAndTap(tester, find.text('¿Y los sensores?'));
    expect(find.textContaining('todavía no recibe esas'), findsOneWidget);
    // Qué hacer y el aviso honesto, con el botón del 911, una sola vez y
    // debajo de cualquier pestaña (E-12, E-13).
    await scrollTo(tester, find.text(FloodSafetyBox.message));
    expect(find.text('Llamar al 911'), findsOneWidget);

    // Las alertas: un día tranquilo no tiene ninguna.
    await scrollAndTap(tester, find.text('Alertas'));
    await scrollTo(tester, find.text('Sin alertas en los últimos 7 días'));
    expect(find.text('Río Malacatos (centro)'), findsNothing);
    await scrollTo(tester, find.text(FloodSafetyBox.message));
    expect(find.text('Llamar al 911'), findsOneWidget);

    // El periódico, en una lista corta; cada dato se abre para decir qué
    // significa.
    await scrollAndTap(tester, find.text('Periódico'));
    await scrollTo(tester, find.text('Dato editorial'));
    expect(find.text('Toca un dato para ver qué significa.'), findsOneWidget);
    expect(find.textContaining('el agua se sale del cauce'), findsNothing);
    await scrollAndTap(tester, find.text('Inundaciones'));
    expect(find.textContaining('el agua se sale del cauce'), findsOneWidget);

    // Tocar la tarjeta que asoma al lado elige ese río, en la misma pestaña,
    // con sus datos cerrados.
    await _scrollBack(tester, find.byType(RiverCarousel));
    await _tapNextCard(tester);
    await scrollTo(tester, find.text('2 de 2'));
    expect(find.text('Sin foto de este río todavía.'), findsOneWidget);
    await scrollTo(tester, find.text('Conocer el Río Zamora →'));
    expect(find.textContaining('el agua se sale del cauce'), findsNothing);

    // Deslizar también.
    await _scrollBack(tester, find.byType(RiverCarousel));
    await tester.fling(find.byType(PageView), const Offset(300, 0), 1000);
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('1 de 2'));
    await scrollTo(tester, find.textContaining('Dato editorial, no medición'));
    expect(find.text('Conocer el Río Malacatos →'), findsOneWidget);
  });

  testWidgets('cambiar de río, de pestaña o desplazarse no vuelve a pedir el '
      'caudal', (tester) async {
    final flows = FakeRiverFlowRepository();
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.waterQuality,
      flows: flows,
    );
    // Lo piden las alertas y el caudal; el repositorio de verdad lo reusa
    // (ver geoglows_river_flow_repository_test).
    final before = flows.requests;

    await scrollTo(tester, find.byType(RiverCarousel));
    await _tapNextCard(tester);
    // La pestaña del caudal se arma de nuevo al volver a ella, pero el
    // caudal lo pide la pantalla, no la pestaña (E-13).
    await scrollAndTap(tester, find.text('Periódico'));
    await scrollTo(tester, find.text('Llamar al 911'));
    await _scrollBack(tester, find.byType(RiverCarousel));
    await tester.fling(find.byType(PageView), const Offset(300, 0), 1000);
    await tester.pumpAndSettle();
    await scrollAndTap(tester, find.text('Caudal'));
    await scrollTo(tester, find.text('Río Malacatos (centro)'));

    expect(flows.requests, before);
  });

  testWidgets('sin conexión, el caudal y las alertas se reintentan', (
    tester,
  ) async {
    final flows = FakeRiverFlowRepository(null, const NetworkFailure());
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.waterQuality,
      flows: flows,
    );

    // Sin pronóstico no se puede saber si hay alertas: se dice, no se calla,
    // y van primero (ADR-0041), fuera de las pestañas (E-13).
    expect(find.text('Alertas'), findsOneWidget);
    expect(find.text('Sin alertas en los últimos 7 días'), findsNothing);
    expect(find.text('Parece que no hay conexión').first, findsOneWidget);
    await scrollTo(tester, find.byType(RiverCarousel));
    expect(_inCarousel('Sin caudal por ahora'), findsWidgets);
    // Lo demás de la pantalla sí se ve.
    await scrollAndTap(tester, find.text('Periódico'));
    await scrollTo(tester, find.text('Dato editorial'));

    flows.failure = null;
    await _scrollBack(tester, find.text('Alertas'));
    await scrollAndTap(tester, find.text('Intentar otra vez').first);
    // Ya se sabe que no hay ninguna vigente: pasan a su pestaña.
    await scrollAndTap(tester, find.text('Alertas'));
    await scrollTo(tester, find.text('Sin alertas en los últimos 7 días'));
    // Queda el reintento del caudal, en la suya.
    await scrollAndTap(tester, find.text('Caudal'));
    await scrollAndTap(tester, find.text('Intentar otra vez'));
    expect(find.text('Río Malacatos (centro)'), findsOneWidget);
    expect(find.text('Intentar otra vez'), findsNothing);
    await _scrollBack(tester, find.byType(RiverCarousel));
    expect(_inCarousel('0.9 m³/s'), findsOneWidget);
  });

  testWidgets('con el texto al 200 % las tarjetas crecen y no se cortan', (
    tester,
  ) async {
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.waterQuality,
      flows: FakeRiverFlowRepository([
        testForecast(
          from: DateTime.now().subtract(const Duration(hours: 1)),
          flows: const [12, 18, 26, 34, 28, 20],
        ),
      ]),
    );
    await scrollTo(tester, find.byType(RiverCarousel));
    final normal = tester.getSize(find.byType(PageView)).height;

    tester.platformDispatcher.textScaleFactorTestValue = 2;
    await tester.pumpAndSettle();
    await scrollTo(tester, find.byType(RiverCarousel));

    // Un desborde haría fallar la prueba.
    expect(tester.getSize(find.byType(PageView)).height, greaterThan(normal));
    expect(_inCarousel('Peligro alto'), findsOneWidget);
  });

  testWidgets('cuando el caudal sube, el río y su peligro se ven arriba', (
    tester,
  ) async {
    final now = DateTime.now();
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.waterQuality,
      flows: FakeRiverFlowRepository([
        testForecast(
          from: now.subtract(const Duration(hours: 1)),
          flows: const [12, 18, 26, 34, 28, 20],
        ),
      ]),
    );

    // La alerta la calcula la app con el mismo pronóstico (ADR-0040) y,
    // vigente, va antes que los ríos (ADR-0041).
    expect(find.text('1 vigente').hitTestable(), findsOneWidget);
    expect(find.text('Alerta'), findsOneWidget);
    expect(
      find.textContaining('Peligro alto: el pronóstico llega a 34'),
      findsOneWidget,
    );
    await scrollTo(tester, find.byType(RiverCarousel));
    expect(_inCarousel('Peligro alto'), findsOneWidget);
    await scrollTo(tester, find.byType(DangerScale));
    expect(find.text('Peligro alto · alerta'), findsOneWidget);
  });

  testWidgets('enlaza los avisos y abre el río que pide la ficha', (
    tester,
  ) async {
    final app = await pumpGuardianesApp(
      tester,
      location: AppRoutes.waterQuality,
    );

    await scrollAndTap(tester, find.text('Alertas'));
    await scrollTo(tester, find.text('Recibir los avisos en tu teléfono →'));
    await scrollAndTap(
      tester,
      find.text('Recibir los avisos en tu teléfono →'),
    );
    expect(app.location, AppRoutes.floodNotices);

    // Con Eco-Datos ya abierto en el primer río, "Estado de este río" de
    // otra ficha cambia de río.
    app.router.go(AppRoutes.waterQuality);
    await tester.pumpAndSettle();
    app.router.go(AppRoutes.waterQualityFor('zamora'));
    await tester.pumpAndSettle();
    // La lista vuelve a donde estaba, debajo del carrusel.
    await _scrollBack(tester, find.byType(RiverCarousel));
    await scrollTo(tester, find.text('2 de 2'));
    await scrollAndTap(tester, find.text('Periódico'));
    await scrollTo(tester, find.text('Conocer el Río Zamora →'));
  });
}
