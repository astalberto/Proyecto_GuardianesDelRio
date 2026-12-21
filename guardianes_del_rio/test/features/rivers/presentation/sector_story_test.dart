import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/domain/entities/sector.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/pump_app.dart';

// "Del periódico" en la ficha del sector: el conteo es el de las secciones
// que se ven, y el titular no se repite cuando ya es el de la primera.
void main() {
  Future<void> open(WidgetTester tester, Sector sector) async {
    await pumpGuardianesApp(
      tester,
      location: AppRoutes.sector(sector.id),
      rivers: FakeRiverRepository(sectors: [sector]),
    );
    await scrollTo(tester, find.text('Del periódico'));
  }

  SectorSection section(String title, {bool empty = false}) => SectorSection(
    id: title,
    title: title,
    paragraphs: empty ? const [] : ['Texto de $title.'],
  );

  testWidgets('cuenta solo las secciones que muestra', (tester) async {
    await open(
      tester,
      testSector(
        'A1',
        'Capulí II',
        sections: [
          section('Historia del barrio'),
          section('Sin texto todavía', empty: true),
          section('El río'),
        ],
      ),
    );

    expect(find.text('Sin texto todavía'), findsNothing);
    final header = find
        .ancestor(of: find.text('Del periódico'), matching: find.byType(Row))
        .first;
    expect(
      find.descendant(of: header, matching: find.text('2')),
      findsOneWidget,
    );
  });

  testWidgets('no repite el titular si es el de la primera sección', (
    tester,
  ) async {
    await open(
      tester,
      testSector(
        'A1',
        'Capulí II',
        headline: 'Historia del barrio',
        sections: [section('Historia del barrio'), section('El río')],
      ),
    );

    expect(find.text('Historia del barrio'), findsOneWidget);
  });

  testWidgets('muestra el titular si es otro', (tester) async {
    await open(
      tester,
      testSector(
        'A1',
        'Capulí II',
        headline: 'Un barrio que crece',
        sections: [section('Historia del barrio')],
      ),
    );

    expect(find.text('Un barrio que crece'), findsOneWidget);
    expect(find.text('Historia del barrio'), findsOneWidget);
  });

  testWidgets('muestra 3 secciones y "Ver las…" abre el resto (E-12)', (
    tester,
  ) async {
    await open(
      tester,
      testSector(
        'A1',
        'Capulí II',
        sections: [for (var i = 1; i <= 5; i++) section('Sección $i')],
      ),
    );

    await scrollTo(tester, find.text('Sección 3'));
    expect(find.text('Sección 4'), findsNothing);
    await scrollAndTap(tester, find.text('Ver las 5 secciones'));
    expect(find.text('Sección 5'), findsOneWidget);
    expect(find.text('Ver las 5 secciones'), findsNothing);
  });

  testWidgets('con 3 secciones o menos no ofrece ver más', (tester) async {
    await open(
      tester,
      testSector(
        'A1',
        'Capulí II',
        sections: [for (var i = 1; i <= 3; i++) section('Sección $i')],
      ),
    );

    await scrollTo(tester, find.text('Sección 3'));
    expect(find.textContaining('Ver las'), findsNothing);
  });

  testWidgets('los titulares van plegados (E-12)', (tester) async {
    await open(
      tester,
      testSector(
        'A1',
        'Capulí II',
        sections: [section('Historia del barrio')],
        news: const [
          SectorNews(headline: 'Limpian el río', body: 'Con los vecinos.'),
          SectorNews(headline: 'Nuevo puente'),
        ],
      ),
    );

    expect(find.text('Limpian el río'), findsNothing);
    await scrollAndTap(tester, find.text('Ver los 2 titulares del periódico'));
    expect(find.text('Limpian el río'), findsOneWidget);
    expect(find.text('Nuevo puente'), findsOneWidget);
  });
}
