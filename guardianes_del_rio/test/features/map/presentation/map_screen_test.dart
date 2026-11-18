import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guardianes_del_rio/core/navigation/app_routes.dart';
import 'package:guardianes_del_rio/core/widgets/map/river_map.dart';

import '../../../helpers/pump_app.dart';

/// Mapa de prueba: anota cada orden con el alto de panel que conocía entonces.
final class _MapProbe implements RiverMapCommands {
  final focusLog = <({String target, double inset})>[];
  late RiverMapProps props;

  @override
  void zoomBy(double levels) {}

  @override
  void fitAll() {}

  @override
  void focusSpot(String spotId) =>
      focusLog.add((target: spotId, inset: props.bottomInset));

  @override
  void focusRiver(String riverId) =>
      focusLog.add((target: riverId, inset: props.bottomInset));
}

class _ProbeMap extends StatefulWidget {
  const _ProbeMap({required this.props, required this.probe});

  final RiverMapProps props;
  final _MapProbe probe;

  @override
  State<_ProbeMap> createState() => _ProbeMapState();
}

class _ProbeMapState extends State<_ProbeMap> {
  @override
  void initState() {
    super.initState();
    widget.probe.props = widget.props;
    widget.props.controller?.attach(widget.probe);
  }

  @override
  void didUpdateWidget(_ProbeMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    widget.probe.props = widget.props;
  }

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}

void main() {
  late _MapProbe probe;

  Future<void> pumpMap(WidgetTester tester) => pumpGuardianesApp(
    tester,
    location: AppRoutes.map,
    mapBuilder: (props) => _ProbeMap(props: props, probe: probe),
  );

  setUp(() => probe = _MapProbe());

  testWidgets('al tocar un hito, el mapa centra con el panel ya abierto', (
    tester,
  ) async {
    await pumpMap(tester);
    final collapsedInset = probe.props.bottomInset;

    probe.props.onSpotTap!('A3');
    await tester.pumpAndSettle();

    expect(find.text('Ver ficha del sector →'), findsOneWidget);
    expect(probe.props.bottomInset, greaterThan(collapsedInset));
    expect(probe.focusLog, [(target: 'A3', inset: probe.props.bottomInset)]);
  });

  testWidgets('al tocar un río, el mapa centra con el panel ya abierto', (
    tester,
  ) async {
    await pumpMap(tester);
    final collapsedInset = probe.props.bottomInset;

    await tester.tap(find.bySemanticsLabel('Ver Río Zamora'));
    await tester.pumpAndSettle();

    expect(find.text('Ver detalle del río →'), findsOneWidget);
    expect(probe.props.bottomInset, greaterThan(collapsedInset));
    expect(probe.focusLog, [
      (target: 'zamora', inset: probe.props.bottomInset),
    ]);
  });

  testWidgets('en una pantalla baja el panel abierto deja ver el mapa', (
    tester,
  ) async {
    await pumpMap(tester);
    tester.view.physicalSize = const Size(360 * 3, 600 * 3);
    await tester.pumpAndSettle();

    probe.props.onSpotTap!('A3');
    await tester.pumpAndSettle();

    final mapHeight = tester.getSize(find.byType(_ProbeMap)).height;
    expect(probe.props.bottomInset / mapHeight, lessThanOrEqualTo(0.62));
  });
}
