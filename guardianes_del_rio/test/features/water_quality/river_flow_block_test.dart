import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/core_providers.dart';
import 'package:guardianes_del_rio/core/domain/repositories/external_link_repository.dart';
import 'package:guardianes_del_rio/core/widgets/gdr_common.dart';
import 'package:guardianes_del_rio/core/widgets/gdr_form.dart';
import 'package:guardianes_del_rio/core/domain/entities/river_flow.dart';
import 'package:guardianes_del_rio/features/water_quality/presentation/widgets/danger_scale.dart';
import 'package:guardianes_del_rio/features/water_quality/presentation/widgets/flow_chart.dart';
import 'package:guardianes_del_rio/features/water_quality/presentation/widgets/river_flow_block.dart';
import 'package:guardianes_del_rio/features/water_quality/presentation/widgets/sensors_block.dart';

import '../../helpers/fake_river_flow_repository.dart';
import '../../helpers/pump_app.dart';

final _now = DateTime(2026, 12, 12, 11, 55);
final _start = DateTime(2026, 12, 12, 10);

/// Un día tranquilo de época seca, como el de hoy.
const _quiet = [0.9, 0.9, 1.0, 1.2, 1.0, 0.8, 0.8, 0.8, 0.9];

ReachFlow _flow(
  List<double> flows, {
  String id = 'malacatos-centro',
  String label = 'río Malacatos (centro)',
  DateTime? updatedAt,
}) => testReachFlow(
  testForecast(
    id: id,
    label: label,
    from: _start,
    flows: flows,
    updatedAt: updatedAt,
  ),
  now: _now,
);

Future<void> _pumpBlock(
  WidgetTester tester,
  List<ReachFlow> flows, {
  String riverId = 'malacatos',
  VoidCallback? onRetry,
}) => pumpScreen(
  tester,
  GdrScreen(
    children: [
      RiverFlowBlock(
        flows: AsyncData(flows),
        riverId: riverId,
        onRetry: onRetry ?? () {},
      ),
    ],
  ),
);

/// Abre "Ver los próximos 3 días", donde van el gráfico y los días.
Future<void> _openDays(WidgetTester tester) =>
    scrollAndTap(tester, find.text('Ver los próximos 3 días'));

/// Lo que dibujó el gráfico: dónde quedó el máximo y dónde cada texto (primero
/// el nombre del nivel y después, si cabe, el valor).
({Offset peak, List<Offset> texts, Size size}) _painted(WidgetTester tester) {
  final chart = find.descendant(
    of: find.byType(FlowChart),
    matching: find.byType(CustomPaint),
  );
  late Offset peak;
  final texts = <Offset>[];
  expect(
    chart,
    paints..everything((method, arguments) {
      if (method == #drawCircle) peak = arguments[0] as Offset;
      if (method == #drawParagraph) texts.add(arguments[1] as Offset);
      return true;
    }),
  );
  return (peak: peak, texts: texts, size: tester.getSize(chart));
}

final class _Links implements ExternalLinkRepository {
  _Links({this.opens = true});

  final bool opens;
  final List<Uri> opened = [];

  @override
  Future<bool> open(Uri uri) async {
    opened.add(uri);
    return opens;
  }
}

void main() {
  // Con la fuente de las pruebas cada letra es un cuadrado: los textos del
  // gráfico medirían el doble y las posiciones no serían las de la app.
  setUpAll(() async {
    final bytes = File('assets/fonts/PlusJakartaSans-ExtraBold.ttf');
    await (FontLoader(
          'PlusJakartaSans',
        )..addFont(Future.value(ByteData.sublistView(bytes.readAsBytesSync()))))
        .load();
  });

  group('RiverFlowBlock', () {
    testWidgets('un río tranquilo muestra el caudal como estimación', (
      tester,
    ) async {
      await _pumpBlock(tester, [_flow(_quiet)]);

      // Con un solo tramo no hay nada que elegir.
      expect(find.byType(GdrChoicePill), findsNothing);
      expect(find.text('Río Malacatos (centro)'), findsOneWidget);
      // Qué tan peligroso está, en texto y no solo en color (§12).
      expect(find.text('Sin crecida prevista'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Nivel de peligro: Sin crecida prevista, 1 de 3'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('0.9 m³/s, ahora, según el modelo'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('1.2 m³/s, máximo, hoy a las 19:00'),
        findsOneWidget,
      );
      expect(find.textContaining('no muestra una crecida'), findsOneWidget);
      // El gráfico, los sectores y la fuente son detalle: van cerrados (E-12).
      expect(find.byType(FlowChart), findsNothing);
      expect(find.text('Sectores cercanos: La Tebaida.'), findsNothing);
      await _openDays(tester);
      expect(
        find.bySemanticsLabel(RegExp('^Gráfico del caudal estimado hasta')),
        findsOneWidget,
      );
      await scrollTo(tester, find.text('Fuente: modelo GEOGLOWS · estimado'));
      expect(find.text('Sectores cercanos: La Tebaida.'), findsOneWidget);
      await scrollTo(tester, find.textContaining('CC BY 4.0'));
      expect(
        find.textContaining('No es un sensor ni un dato oficial'),
        findsOneWidget,
      );
      expect(find.text('Este pronóstico está atrasado'), findsNothing);
    });

    testWidgets('los mismos datos están en texto, día por día', (tester) async {
      await _pumpBlock(tester, [_flow(_quiet)]);

      await _openDays(tester);
      await scrollTo(tester, find.text('0.8 a 0.9 m³/s'));

      expect(find.text('Hoy'), findsOneWidget);
      expect(find.text('0.9 a 1.2 m³/s'), findsOneWidget);
      expect(find.text('0.8 a 0.9 m³/s'), findsOneWidget);
    });

    testWidgets('en vigilancia y en alerta lo dice y qué hacer', (
      tester,
    ) async {
      await _pumpBlock(tester, [
        _flow(const [2.1, 9.8, 24.6, 8.6, 3.1]),
      ]);
      expect(find.text('Peligro moderado · vigilancia'), findsOneWidget);
      expect(
        find.bySemanticsLabel(
          'Nivel de peligro: Peligro moderado · vigilancia, 2 de 3',
        ),
        findsOneWidget,
      );
      expect(
        find.textContaining('Mantente lejos de la orilla'),
        findsOneWidget,
      );

      await _pumpBlock(tester, [
        _flow(const [2.1, 9.8, 44.6, 8.6, 3.1]),
      ]);
      expect(find.text('Peligro alto · alerta'), findsOneWidget);
      // Qué hacer con detalle, y el 911, lo dicen las alertas (E-12).
      expect(find.textContaining('ni cruces el río'), findsOneWidget);
    });

    testWidgets('avisa si un tramo se quedó atrás, con su fecha', (
      tester,
    ) async {
      await _pumpBlock(tester, [
        _flow(_quiet, id: 'sur', label: 'río Malacatos (sur)'),
        _flow(_quiet, updatedAt: DateTime(2026, 12, 11, 10, 20)),
      ]);

      expect(find.text('Este pronóstico está atrasado'), findsOneWidget);
      expect(
        find.textContaining('Es de ayer a las 10:20 y puede haber cambiado'),
        findsOneWidget,
      );
      expect(find.text('Río Malacatos (sur)'), findsOneWidget);
    });

    testWidgets('muestra un tramo a la vez, empezando por el que más '
        'preocupa (E-13)', (tester) async {
      await _pumpBlock(tester, [
        _flow(_quiet, id: 'sur', label: 'río Malacatos (sur)'),
        _flow(const [2.1, 9.8, 24.6, 8.6, 3.1]),
      ]);

      // El centro llega a vigilancia: va primero, como en el carrusel.
      expect(find.text('Río Malacatos (centro)'), findsOneWidget);
      expect(find.text('Río Malacatos (sur)'), findsNothing);
      expect(find.byType(DangerScale), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Centro')).dx,
        lessThan(tester.getTopLeft(find.text('Sur')).dx),
      );

      await scrollAndTap(tester, find.text('Sur'));
      expect(find.text('Río Malacatos (sur)'), findsOneWidget);
      expect(find.text('Río Malacatos (centro)'), findsNothing);
      expect(find.text('Sin crecida prevista'), findsOneWidget);
    });

    testWidgets('un río sin pronóstico lo dice y deja reintentar', (
      tester,
    ) async {
      var retries = 0;
      await _pumpBlock(
        tester,
        [_flow(_quiet)],
        riverId: 'jipiro',
        onRetry: () => retries++,
      );

      expect(find.text('Sin caudal por ahora'), findsOneWidget);
      expect(find.byType(FlowChart), findsNothing);
      await scrollAndTap(tester, find.text('Intentar otra vez'));
      expect(retries, 1);
    });
  });

  group('FlowChart', () {
    testWidgets('con poca agua la línea queda abajo, no parece una crecida', (
      tester,
    ) async {
      await _pumpBlock(tester, [_flow(_quiet)]);
      await _openDays(tester);

      // 1.2 de 21.8 m³/s: la escala llega hasta la vigilancia.
      final (:peak, :texts, :size) = _painted(tester);
      expect(peak.dy, greaterThan(size.height * 0.85));
      expect(texts, hasLength(2));
    });

    testWidgets('con dos crecidas, el nombre del nivel va entre las dos', (
      tester,
    ) async {
      await _pumpBlock(tester, [
        _flow(const [
          6.1, 8.4, 14.0, 22.8, 37.2, 44.6, 39.2, 24.4, 18.1, 13.6, 10.4, //
          8.8, 7.2, 6.1, 6.0, 9.2, 16.9, 33.6, 38.5, 29.6, 14.7, 9.5, 6.3, //
          5.2, 4.1,
        ]),
      ]);
      await _openDays(tester);

      final (:peak, :texts, :size) = _painted(tester);
      // La primera pasa en el punto 5 de 24 y la segunda, en el 18.
      expect(texts.first.dx, greaterThan(peak.dx));
      expect(texts.first.dx, lessThan(size.width * 14 / 24));
    });

    testWidgets('el valor se omite si taparía el nombre del nivel', (
      tester,
    ) async {
      await _pumpBlock(tester, [
        _flow(const [
          2.1, 2.4, 4.0, 5.8, 6.2, 6.6, 7.2, 8.4, 9.1, 11.6, 15.4, 19.8, //
          22.2, 18.1, 14.0, 10.2, 8.9, 7.6, 6.5, 5.6, 4.7, 4.5, 4.3, 4.2, 4.1,
        ]),
      ]);
      await _openDays(tester);

      expect(_painted(tester).texts, hasLength(1));
      // Sigue en la tarjeta.
      expect(
        find.bySemanticsLabel('22.2 m³/s, máximo, mañana a las 22:00'),
        findsOneWidget,
      );
    });
  });

  group('SensorsBlock', () {
    Future<void> pump(WidgetTester tester, _Links links) => pumpScreen(
      tester,
      const GdrScreen(children: [SensorsBlock()]),
      overrides: [externalLinkRepositoryProvider.overrideWithValue(links)],
    );

    testWidgets('dice quién mide los ríos y abre su página', (tester) async {
      final links = _Links();
      await pump(tester, links);
      // Va plegado: lo abre quien busca una medición (E-12).
      await scrollAndTap(tester, find.text('¿Y los sensores?'));

      // Lo que dice la propia página de HydroMet: nivel y caudal, en puntos
      // de la ciudad.
      expect(
        find.textContaining(
          'La Universidad Nacional de Loja mide con sensores el nivel y el '
          'caudal del agua en puntos de la ciudad',
        ),
        findsOneWidget,
      );
      await scrollAndTap(tester, find.text('Abrir HydroMet, de la UNL →'));
      expect(links.opened, [Uri.parse('https://redhidro.unl.edu.ec/')]);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('si no se puede abrir, lo dice', (tester) async {
      await pump(tester, _Links(opens: false));
      await scrollAndTap(tester, find.text('¿Y los sensores?'));

      await scrollAndTap(tester, find.text('Abrir HydroMet, de la UNL →'));
      expect(
        find.text('No pudimos abrir la página de HydroMet.'),
        findsOneWidget,
      );
    });
  });
}
