import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../domain/entities/river.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_typography.dart';
import 'river_map.dart';

/// Mapa esquemático del estándar (§7.3), dibujado con el trazado real de los
/// ríos. No necesita red: es la vista previa de Inicio y el respaldo del mapa
/// cuando no hay token, conexión o estamos en pruebas.
class SchematicRiverMap extends StatefulWidget {
  const SchematicRiverMap({
    super.key,
    required this.props,
    this.bounds = GeoBounds.loja,
    this.interactive = true,
    this.cover = false,
    this.labeledSpotIds,
  });

  final RiverMapProps props;
  final GeoBounds bounds;

  /// Permite mover y hacer zoom con los dedos.
  final bool interactive;

  /// Llena el recuadro recortando los bordes, en vez de mostrar todo.
  final bool cover;

  /// Hitos con etiqueta; si es `null`, se etiquetan los que quepan.
  final Set<String>? labeledSpotIds;

  @override
  State<SchematicRiverMap> createState() => _SchematicRiverMapState();
}

class _SchematicRiverMapState extends State<SchematicRiverMap>
    with SingleTickerProviderStateMixin
    implements RiverMapCommands {
  static const _maxScale = 9.0;
  static const _tapRadius = 26.0;
  static const _riverTapRadius = 16.0;

  late final AnimationController _animation = AnimationController(
    vsync: this,
    duration: AppMotion.standard,
  )..addListener(_onAnimate);

  _MapView _view = const _MapView(1, Offset.zero);
  _MapView _from = const _MapView(1, Offset.zero);
  _MapView _to = const _MapView(1, Offset.zero);
  Size _size = Size.zero;

  double _gestureScale = 1;
  Offset _gestureFocal = Offset.zero;

  @override
  void initState() {
    super.initState();
    widget.props.controller?.attach(this);
  }

  @override
  void didUpdateWidget(SchematicRiverMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.props.controller != widget.props.controller) {
      oldWidget.props.controller?.detach(this);
      widget.props.controller?.attach(this);
    }
  }

  @override
  void dispose() {
    widget.props.controller?.detach(this);
    _animation.dispose();
    super.dispose();
  }

  _Projection get _projection => _Projection(
    Size(_size.width, math.max(1, _size.height - widget.props.bottomInset)),
    widget.bounds,
    cover: widget.cover,
  );

  void _onAnimate() {
    final t = AppMotion.easeOut.transform(_animation.value);
    setState(() => _view = _MapView.lerp(_from, _to, t));
  }

  void _animateTo(_MapView target) {
    final clamped = _clamp(target);
    if (MediaQuery.disableAnimationsOf(context)) {
      setState(() => _view = clamped);
      return;
    }
    _from = _view;
    _to = clamped;
    _animation.forward(from: 0);
  }

  _MapView _clamp(_MapView view) {
    final scale = view.scale.clamp(1.0, _maxScale);
    final maxX = _size.width * (scale - 1) * 0.5 + _size.width * 0.25;
    final maxY = _size.height * (scale - 1) * 0.5 + _size.height * 0.25;
    final center = Offset(_size.width / 2, _size.height / 2);
    final centered = center - center * scale;
    final delta = view.pan - centered;
    return _MapView(
      scale,
      centered +
          Offset(delta.dx.clamp(-maxX, maxX), delta.dy.clamp(-maxY, maxY)),
    );
  }

  Offset get _visibleCenter => Offset(
    _size.width / 2,
    math.max(1, _size.height - widget.props.bottomInset) / 2,
  );

  _MapView _centeredOn(Offset base, double scale) =>
      _MapView(scale, _visibleCenter - base * scale);

  @override
  void zoomBy(double levels) {
    final scale = (_view.scale * math.pow(1.7, levels)).clamp(1.0, _maxScale);
    final base = (_visibleCenter - _view.pan) / _view.scale;
    _animateTo(_centeredOn(base, scale));
  }

  @override
  void fitAll() => _animateTo(const _MapView(1, Offset.zero));

  @override
  void focusSpot(String spotId) {
    for (final spot in widget.props.scene.spots) {
      if (spot.id != spotId) continue;
      final scale = math.max(_view.scale, 3.4);
      _animateTo(_centeredOn(_projection.project(spot.point), scale));
      return;
    }
  }

  @override
  void focusRiver(String riverId) {
    for (final river in widget.props.scene.rivers) {
      if (river.id != riverId) continue;
      final projection = _projection;
      final points = [
        for (final segment in river.segments)
          for (final point in segment) projection.project(point),
      ];
      if (points.isEmpty) return;
      final box = points
          .skip(1)
          .fold<Rect>(
            Rect.fromPoints(points.first, points.first),
            (rect, point) =>
                rect.expandToInclude(Rect.fromPoints(point, point)),
          );
      final visible = Size(
        _size.width,
        math.max(1, _size.height - widget.props.bottomInset),
      );
      final scale = math
          .min(
            (visible.width - 64) / math.max(1, box.width),
            (visible.height - 64) / math.max(1, box.height),
          )
          .clamp(1.0, _maxScale);
      _animateTo(_centeredOn(box.center, scale));
      return;
    }
  }

  void _handleTap(Offset position) {
    final props = widget.props;
    final projection = _projection;
    Offset screen(GeoPoint point) => _view.apply(projection.project(point));

    MapSpot? nearestSpot;
    var spotDistance = _tapRadius;
    for (final spot in props.scene.spots) {
      final distance = (screen(spot.point) - position).distance;
      if (distance < spotDistance) {
        spotDistance = distance;
        nearestSpot = spot;
      }
    }
    if (nearestSpot != null) {
      props.onSpotTap?.call(nearestSpot.id);
      return;
    }

    if (props.onRiverTap != null) {
      String? nearestRiver;
      var riverDistance = _riverTapRadius;
      for (final river in props.scene.rivers) {
        for (final segment in river.segments) {
          for (var i = 1; i < segment.length; i++) {
            final distance = _distanceToSegment(
              position,
              screen(segment[i - 1]),
              screen(segment[i]),
            );
            if (distance < riverDistance) {
              riverDistance = distance;
              nearestRiver = river.id;
            }
          }
        }
      }
      if (nearestRiver != null) {
        props.onRiverTap!(nearestRiver);
        return;
      }
    }
    props.onBackgroundTap?.call();
  }

  void _onScaleStart(ScaleStartDetails details) {
    _animation.stop();
    _gestureScale = _view.scale;
    _gestureFocal = (details.localFocalPoint - _view.pan) / _view.scale;
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    final scale = (_gestureScale * details.scale).clamp(1.0, _maxScale);
    setState(() {
      _view = _clamp(
        _MapView(scale, details.localFocalPoint - _gestureFocal * scale),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final interactive = widget.interactive;
    return Semantics(
      label: 'Mapa de los ríos de Loja',
      child: LayoutBuilder(
        builder: (context, constraints) {
          _size = constraints.biggest;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (details) => _handleTap(details.localPosition),
            onScaleStart: interactive ? _onScaleStart : null,
            onScaleUpdate: interactive ? _onScaleUpdate : null,
            child: ClipRect(
              child: CustomPaint(
                size: _size,
                painter: _SchematicPainter(
                  props: widget.props,
                  projection: _projection,
                  view: _view,
                  labeledSpotIds: widget.labeledSpotIds,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

double _distanceToSegment(Offset p, Offset a, Offset b) {
  final ab = b - a;
  final lengthSquared = ab.distanceSquared;
  if (lengthSquared == 0) return (p - a).distance;
  final ap = p - a;
  final t = ((ap.dx * ab.dx + ap.dy * ab.dy) / lengthSquared).clamp(0.0, 1.0);
  return (p - (a + ab * t)).distance;
}

/// Zoom y desplazamiento de la vista.
final class _MapView {
  const _MapView(this.scale, this.pan);

  final double scale;
  final Offset pan;

  Offset apply(Offset base) => base * scale + pan;

  static _MapView lerp(_MapView a, _MapView b, double t) => _MapView(
    a.scale + (b.scale - a.scale) * t,
    Offset.lerp(a.pan, b.pan, t)!,
  );
}

/// Proyección equirrectangular: suficiente para el tamaño de una ciudad.
final class _Projection {
  _Projection(Size size, this.bounds, {required bool cover})
    : _cosLat = math.cos(bounds.center.lat * math.pi / 180) {
    const margin = 22.0;
    final geoWidth = (bounds.east - bounds.west) * _cosLat;
    final geoHeight = bounds.north - bounds.south;
    final scaleX = math.max(1.0, size.width - margin * 2) / geoWidth;
    final scaleY = math.max(1.0, size.height - margin * 2) / geoHeight;
    _scale = cover ? math.max(scaleX, scaleY) : math.min(scaleX, scaleY);
    _originX = (size.width - geoWidth * _scale) / 2;
    _originY = (size.height - geoHeight * _scale) / 2;
  }

  final GeoBounds bounds;
  final double _cosLat;
  late final double _scale;
  late final double _originX;
  late final double _originY;

  Offset project(GeoPoint point) => Offset(
    _originX + (point.lng - bounds.west) * _cosLat * _scale,
    _originY + (bounds.north - point.lat) * _scale,
  );
}

class _SchematicPainter extends CustomPainter {
  const _SchematicPainter({
    required this.props,
    required this.projection,
    required this.view,
    required this.labeledSpotIds,
  });

  final RiverMapProps props;
  final _Projection projection;
  final _MapView view;
  final Set<String>? labeledSpotIds;

  Offset _screen(GeoPoint point) => view.apply(projection.project(point));

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.mapLand);
    _paintGrid(canvas, size);
    _paintRivers(canvas);
    _paintSpots(canvas, size);
  }

  void _paintGrid(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.mapGrid
      ..strokeWidth = 1;
    final step = 44.0 * (view.scale >= 3 ? 2 : 1);
    final startX = view.pan.dx % step;
    final startY = view.pan.dy % step;
    for (var x = startX; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = startY; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  void _paintRivers(Canvas canvas) {
    final selected = props.selectedRiverId;
    for (final river in props.scene.rivers) {
      final path = Path();
      for (final segment in river.segments) {
        for (final (index, point) in segment.indexed) {
          final offset = _screen(point);
          if (index == 0) {
            path.moveTo(offset.dx, offset.dy);
          } else {
            path.lineTo(offset.dx, offset.dy);
          }
        }
      }
      final isSelected = river.id == selected;
      final dimmed = selected != null && !isSelected;
      final width = (river.id == 'jipiro' ? 3.2 : 4.6) + (isSelected ? 1.6 : 0);
      canvas
        ..drawPath(path, _riverPaint(AppColors.surface, width + 3))
        ..drawPath(
          path,
          _riverPaint(
            dimmed ? river.color.withValues(alpha: 0.4) : river.color,
            width,
          ),
        );
    }
  }

  Paint _riverPaint(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  void _paintSpots(Canvas canvas, Size size) {
    final emphasized = props.emphasizedSpotIds;
    final occupied = <Rect>[];
    final spots = [...props.scene.spots]
      ..sort(
        (a, b) => (a.id == props.selectedSpotId ? 1 : 0).compareTo(
          b.id == props.selectedSpotId ? 1 : 0,
        ),
      );

    for (final spot in spots) {
      final center = _screen(spot.point);
      final isSelected = spot.id == props.selectedSpotId;
      final isDimmed =
          !isSelected && emphasized != null && !emphasized.contains(spot.id);
      if (isSelected) {
        canvas
          ..drawCircle(
            center,
            30,
            Paint()..color = AppColors.mapGreen.withValues(alpha: 0.85),
          )
          ..drawCircle(center, 13, Paint()..color = AppColors.lime)
          ..drawCircle(
            center,
            13,
            Paint()
              ..color = AppColors.navy
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2,
          )
          ..drawCircle(center, 4, Paint()..color = AppColors.navy);
        occupied.add(Rect.fromCircle(center: center, radius: 16));
      } else {
        final alpha = isDimmed ? 0.3 : 1.0;
        canvas
          ..drawCircle(
            center,
            6,
            Paint()..color = AppColors.surface.withValues(alpha: alpha),
          )
          ..drawCircle(
            center,
            6,
            Paint()
              ..color = AppColors.navy.withValues(alpha: alpha)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.5,
          );
      }
    }

    // La etiqueta elegida se reserva primero para que nunca quede tapada.
    for (final spot in spots.reversed) {
      final isSelected = spot.id == props.selectedSpotId;
      final isDimmed =
          !isSelected && emphasized != null && !emphasized.contains(spot.id);
      final wanted =
          isSelected || (labeledSpotIds?.contains(spot.id) ?? !isDimmed);
      if (wanted) _paintLabel(canvas, size, spot, isSelected, occupied);
    }
  }

  void _paintLabel(
    Canvas canvas,
    Size size,
    MapSpot spot,
    bool selected,
    List<Rect> occupied,
  ) {
    final painter = TextPainter(
      text: TextSpan(
        text: spot.label,
        style: AppText.chip.copyWith(
          fontSize: 10,
          color: selected ? AppColors.onDark : AppColors.navy,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final center = _screen(spot.point);
    final gap = selected ? 18.0 : 10.0;
    final width = painter.width + 14;
    final height = painter.height + 8;
    final fitsRight = center.dx + gap + width < size.width - 4;
    final left = fitsRight ? center.dx + gap : center.dx - gap - width;
    final rect = Rect.fromLTWH(left, center.dy - height / 2, width, height);
    final blocked = occupied.any((other) => other.overlaps(rect.inflate(2)));
    final outside = rect.top < 0 || rect.bottom > size.height || rect.left < 0;
    if (!selected && (blocked || outside)) return;
    occupied.add(rect);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(AppRadius.pill)),
      Paint()..color = selected ? AppColors.navy : AppColors.surface,
    );
    painter
      ..paint(canvas, Offset(rect.left + 7, rect.top + 4))
      ..dispose();
  }

  @override
  bool shouldRepaint(_SchematicPainter oldDelegate) =>
      oldDelegate.view != view ||
      oldDelegate.props != props ||
      oldDelegate.projection.bounds != projection.bounds;
}
