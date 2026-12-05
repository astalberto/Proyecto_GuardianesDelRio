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
import 'package:mocktail/mocktail.dart';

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

  testWidgets('Eco-Datos dice su fuente y cambia de río con los filtros', (
    tester,
  ) async {
    await pumpGuardianesApp(tester, location: AppRoutes.waterQuality);

    // Primero las alertas (ADR-0036); sin Firebase no hay ninguna.
    expect(find.text('Alertas'), findsOneWidget);
    expect(find.text('Sin alertas en los últimos 7 días'), findsOneWidget);
    // El aviso honesto, con el botón para llamar al 911.
    await scrollTo(tester, find.text(SafetyDisclaimer.message));
    expect(find.text('Llamar al 911'), findsWidgets);
    // Los sensores llegarán (D5): el bloque no muestra valores.
    await scrollTo(tester, find.text('Pronto'));
    expect(find.textContaining('no mostramos valores en vivo'), findsOneWidget);
    await scrollTo(tester, find.text('Río Malacatos'));
    expect(find.text('Río Malacatos'), findsOneWidget);
    expect(find.text('Dato editorial'), findsOneWidget);

    await scrollAndTap(tester, find.text('Zamora'));
    await scrollTo(tester, find.text('Río Zamora'));
    expect(find.text('Río Zamora'), findsOneWidget);

    await scrollTo(tester, find.textContaining('Dato editorial, no medición'));
    expect(find.textContaining('Dato editorial, no medición'), findsOneWidget);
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
    await scrollTo(tester, find.text('Río Zamora'));
    expect(find.text('Río Malacatos'), findsNothing);
  });
}
