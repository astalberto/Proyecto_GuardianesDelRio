import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/map/river_map.dart';
import '../../../../core/domain/entities/river_flow.dart';
import '../flow_texts.dart';

/// El caudal de un tramo, de ahora a 3 días (estándar §7.3 y enmienda E-09):
/// el agua con el color del río, el máximo marcado y, en línea discontinua, el
/// nivel que importa.
///
/// La escala llega siempre hasta ese nivel. En época seca el agua queda abajo
/// del todo, y eso es lo que hay que ver: una subida de 0.3 m³/s no puede
/// parecer una crecida.
class FlowChart extends StatelessWidget {
  const FlowChart({super.key, required this.flow});

  final ReachFlow flow;

  static const _plotHeight = 96.0;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final end = dayName(flow.points.last.at.toLocal(), flow.now);
    return Semantics(
      label: flowChartLabel(flow),
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: _plotHeight + _FlowPainter.headroom(scaler),
              child: CustomPaint(
                painter: _FlowPainter(
                  flow: flow,
                  color: riverColor(flow.reach.riverId),
                  scaler: scaler,
                  direction: Directionality.of(context),
                ),
              ),
            ),
            const SizedBox(height: AppSpace.xxs),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Ahora', style: AppText.helper),
                Text(capitalized(end), style: AppText.helper),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FlowPainter extends CustomPainter {
  const _FlowPainter({
    required this.flow,
    required this.color,
    required this.scaler,
    required this.direction,
  });

  final ReachFlow flow;
  final Color color;
  final TextScaler scaler;
  final TextDirection direction;

  static const _labelGap = 3.0;
  static const _dotRadius = 4.0;

  /// El punto con su borde blanco; a los lados queda este aire para que no se
  /// corte.
  static const _markRadius = _dotRadius + 2;

  /// Arriba, el lugar para escribir el valor del máximo.
  static double headroom(TextScaler scaler) =>
      scaler.scale(AppText.chip.fontSize!) * AppText.chip.height! +
      _labelGap +
      _markRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final threshold = flowThreshold(flow);
    final ceiling = math.max(threshold.flow, flow.peak.flow);
    final top = headroom(scaler);
    final bottom = size.height - 1;
    double yOf(double value) => bottom - value / ceiling * (bottom - top);

    final start = flow.points.first.at;
    final span = flow.points.last.at.difference(start).inMinutes;
    double xOf(DateTime at) =>
        _markRadius +
        at.difference(start).inMinutes / span * (size.width - 2 * _markRadius);

    final water = [
      for (final point in flow.points) Offset(xOf(point.at), yOf(point.flow)),
    ];
    final peak = Offset(xOf(flow.peak.at), yOf(flow.peak.flow));
    final limit = yOf(threshold.flow);

    // El suelo: una línea fina que cierra el agua por debajo.
    canvas.drawLine(
      Offset(0, bottom),
      Offset(size.width, bottom),
      Paint()
        ..color = AppColors.border
        ..strokeWidth = 1,
    );
    _paintWater(canvas, water, bottom);
    _paintThreshold(canvas, limit, size.width);

    final name = _text(
      '${threshold.name} · ${formatFlow(threshold.flow)}',
      AppColors.threshold,
    );
    final nameAt = Offset(
      _clearLeft(water, limit, name.width, size.width),
      limit - _labelGap - name.height,
    );
    name.paint(canvas, nameAt);

    canvas
      ..drawCircle(peak, _markRadius, Paint()..color = AppColors.surface)
      ..drawCircle(peak, _dotRadius, Paint()..color = AppColors.navy);
    // El valor se escribe solo si cabe bajo el nivel o, si lo pasa, sin tapar
    // su nombre: también está en la tarjeta.
    final value = _text('Máximo ${formatFlow(flow.peak.flow)}', AppColors.navy);
    final room = math.max<double>(0, size.width - value.width);
    final valueAt = Offset(
      (peak.dx - value.width / 2).clamp(0.0, room),
      peak.dy - _markRadius - _labelGap - value.height,
    );
    final fits = flow.level == null
        ? valueAt.dy > limit + _labelGap
        : !(valueAt & value.size).overlaps(nameAt & name.size);
    if (fits) value.paint(canvas, valueAt);
    name.dispose();
    value.dispose();
  }

  /// Dónde escribir el nombre del nivel sin tapar el agua que lo pasa: en un
  /// borde del gráfico o, si hay dos crecidas, entre ellas.
  static double _clearLeft(
    List<Offset> water,
    double limit,
    double textWidth,
    double width,
  ) {
    const margin = 2 * _markRadius;
    // Lo más alto que llega el agua bajo el texto, sin contar lo que no pasa
    // el nivel: así todos los huecos valen igual y gana el primero.
    double highest(double left) => water
        .where(
          (point) =>
              point.dx > left - margin && point.dx < left + textWidth + margin,
        )
        .fold(limit, (top, point) => math.min(top, point.dy));
    return [
      width - textWidth,
      0.0,
      for (final point in water)
        if (point.dx + textWidth < width) point.dx,
    ].reduce((best, left) => highest(left) > highest(best) ? left : best);
  }

  void _paintWater(Canvas canvas, List<Offset> points, double bottom) {
    final line = Path()..addPolygon(points, false);
    final area = Path()
      ..addPolygon([
        Offset(points.first.dx, bottom),
        ...points,
        Offset(points.last.dx, bottom),
      ], true);
    canvas
      ..drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              color.withValues(alpha: 0.5),
              color.withValues(alpha: 0.12),
            ],
          ).createShader(area.getBounds()),
      )
      ..drawPath(
        line,
        Paint()
          ..color = AppColors.navy
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      );
  }

  static void _paintThreshold(Canvas canvas, double y, double width) {
    final paint = Paint()
      ..color = AppColors.threshold
      ..strokeWidth = 1.5;
    for (var x = 0.0; x < width; x += 10) {
      canvas.drawLine(Offset(x, y), Offset(math.min(x + 6, width), y), paint);
    }
  }

  TextPainter _text(String text, Color color) => TextPainter(
    text: TextSpan(
      text: text,
      style: AppText.chip.copyWith(color: color),
    ),
    textScaler: scaler,
    textDirection: direction,
  )..layout();

  @override
  bool shouldRepaint(_FlowPainter old) =>
      old.flow != flow || old.color != color || old.scaler != scaler;
}
