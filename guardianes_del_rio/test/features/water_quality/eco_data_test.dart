import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/widgets/safety_disclaimer.dart';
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

    // Primero las alertas (ADR-0037); un día tranquilo no tiene ninguna.
    expect(find.text('Alertas'), findsOneWidget);
    expect(find.text('Sin alertas en los últimos 7 días'), findsOneWidget);
    // El aviso honesto, con el botón para llamar al 911.
    await scrollTo(tester, find.text(SafetyDisclaimer.message));
    expect(find.text('Llamar al 911'), findsWidgets);
    // Un río por tarjeta, con su caudal de ahora (ADR-0040).
    await scrollTo(tester, find.byType(RiverCarousel));
    expect(find.text('Cuánta agua lleva cada río'), findsOneWidget);
    expect(_inCarousel('Río Malacatos'), findsOneWidget);
    expect(_inCarousel('0.9 m³/s'), findsOneWidget);
    // Las pruebas usan dos ríos.
    await scrollTo(tester, find.text('1 de 2'));
    // El detalle del río elegido, siempre como estimación (ADR-0039).
    await scrollTo(tester, find.text('Río Malacatos (centro)'));
    expect(find.text('Estimado'), findsNWidgets(2));
    expect(find.byType(DangerScale), findsOneWidget);
    // Los sensores son de la UNL: la app no muestra sus lecturas (D5).
    await scrollTo(tester, find.text('Abrir HydroMet, de la UNL →'));
    expect(find.textContaining('todavía no recibe esas'), findsOneWidget);
    await scrollTo(tester, find.text('Dato editorial'));

    // Tocar la tarjeta que asoma al lado elige ese río.
    await _scrollBack(tester, find.byType(RiverCarousel));
    await _tapNextCard(tester);
    await scrollTo(tester, find.text('2 de 2'));
    expect(find.text('Sin foto de este río todavía.'), findsOneWidget);
    expect(find.text('Río Malacatos (centro)'), findsNothing);
    await scrollTo(tester, find.text('Conocer el Río Zamora →'));

    // Deslizar también.
    await _scrollBack(tester, find.byType(RiverCarousel));
    await tester.fling(find.byType(PageView), const Offset(300, 0), 1000);
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('1 de 2'));
    await scrollTo(tester, find.textContaining('Dato editorial, no medición'));
    expect(find.text('Conocer el Río Malacatos →'), findsOneWidget);
  });

  testWidgets('cambiar de río o desplazarse no vuelve a pedir el caudal', (
    tester,
  ) async {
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
    // Arriba del todo la lista suelta el carrusel, que queda lejos de la vista.
    await _scrollBack(tester, find.text('Sensores y calidad del agua'));
    expect(find.byType(RiverCarousel, skipOffstage: false), findsNothing);
    await scrollTo(tester, find.byType(RiverCarousel));
    await tester.fling(find.byType(PageView), const Offset(300, 0), 1000);
    await tester.pumpAndSettle();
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

    // Sin pronóstico no se puede saber si hay alertas: se dice, no se calla.
    expect(find.text('Sin alertas en los últimos 7 días'), findsNothing);
    expect(find.text('Parece que no hay conexión').first, findsOneWidget);
    await scrollTo(tester, find.byType(RiverCarousel));
    expect(_inCarousel('Sin caudal por ahora'), findsWidgets);
    // Lo demás de la pantalla sí se ve.
    await scrollTo(tester, find.text('Dato editorial'));

    flows.failure = null;
    await _scrollBack(tester, find.text('Alertas'));
    await scrollAndTap(tester, find.text('Intentar otra vez').first);
    expect(find.text('Sin alertas en los últimos 7 días'), findsOneWidget);
    // Queda el reintento del caudal, más abajo.
    await scrollTo(tester, find.text('Intentar otra vez'));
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

    // La alerta la calcula la app con el mismo pronóstico (ADR-0040).
    expect(find.text('1 vigente'), findsOneWidget);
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
    await scrollTo(tester, find.text('2 de 2'));
    await scrollTo(tester, find.text('Conocer el Río Zamora →'));
  });
}
