import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../widgets/map/river_map.dart';
import '../../widgets/map/schematic_river_map.dart';

const _riversSource = 'gdr-rivers';
const _spotsSource = 'gdr-spots';
const _riverCasing = 'gdr-river-casing';
const _riverLine = 'gdr-river-line';
const _riverTouch = 'gdr-river-touch';
const _riverLabel = 'gdr-river-label';
const _spotHalo = 'gdr-spot-halo';
const _spotDot = 'gdr-spot-dot';
const _spotSelected = 'gdr-spot-selected';
const _spotLabel = 'gdr-spot-label';
const _spotLabelSelected = 'gdr-spot-label-selected';

/// Hasta dónde llega la cámara. Mapbox mantiene toda la vista dentro de estos
/// límites, así que son más amplios que [GeoBounds.loja]: con los de la ciudad,
/// un teléfono angosto no podría alejarse lo suficiente para ver todos los
/// hitos por encima del panel.
const _cameraBounds = GeoBounds(
  south: -4.30,
  west: -79.50,
  north: -3.70,
  east: -78.92,
);
const _minZoom = 9.0;
const _maxZoom = 17.5;

String _hex(Color color) =>
    '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

int _argb(Color color) => color.toARGB32();

/// Mapa real de Mapbox (ADR-0005) con la piel del estándar: base clara, ríos en
/// sus colores e hitos con etiqueta en píldora (§7.3).
///
/// Si el estilo no carga (sin token o sin conexión), muestra el mapa
/// esquemático, que no necesita red.
class MapboxRiverMap extends StatefulWidget {
  const MapboxRiverMap({super.key, required this.props});

  final RiverMapProps props;

  @override
  State<MapboxRiverMap> createState() => _MapboxRiverMapState();
}

class _MapboxRiverMapState extends State<MapboxRiverMap>
    implements RiverMapCommands {
  MapboxMap? _map;
  bool _styleReady = false;
  bool _failed = false;

  RiverMapProps get _props => widget.props;

  @override
  void initState() {
    super.initState();
    _props.controller?.attach(this);
  }

  @override
  void didUpdateWidget(MapboxRiverMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    final old = oldWidget.props;
    if (old.controller != _props.controller) {
      old.controller?.detach(this);
      _props.controller?.attach(this);
    }
    if (old.selectedSpotId != _props.selectedSpotId ||
        old.selectedRiverId != _props.selectedRiverId ||
        old.emphasizedSpotIds != _props.emphasizedSpotIds) {
      _applyState();
    }
    if (old.bottomInset != _props.bottomInset && _styleReady) {
      _applyOrnaments();
    }
  }

  @override
  void dispose() {
    _props.controller?.detach(this);
    super.dispose();
  }

  void _onMapCreated(MapboxMap map) {
    _map = map;
    map.gestures.updateSettings(
      GesturesSettings(
        rotateEnabled: false,
        pitchEnabled: false,
        simultaneousRotateAndPinchToZoomEnabled: false,
      ),
    );
    map.setBounds(
      CameraBoundsOptions(
        bounds: CoordinateBounds(
          southwest: _point(_cameraBounds.west, _cameraBounds.south),
          northeast: _point(_cameraBounds.east, _cameraBounds.north),
          infiniteBounds: false,
        ),
        minZoom: _minZoom,
        maxZoom: _maxZoom,
      ),
    );
    map
      ..addInteraction(
        TapInteraction.onMap((_) => _props.onBackgroundTap?.call()),
        interactionID: 'gdr-tap-map',
      )
      ..addInteraction(
        TapInteraction(FeaturesetDescriptor(layerId: _riverTouch), (
          feature,
          _,
        ) {
          final id = feature.properties['id'];
          if (id is String) _props.onRiverTap?.call(id);
        }, radius: 10),
        interactionID: 'gdr-tap-river',
      )
      ..addInteraction(
        TapInteraction(FeaturesetDescriptor(layerId: _spotDot), (feature, _) {
          final id = feature.properties['id'];
          if (id is String) _props.onSpotTap?.call(id);
        }, radius: 22),
        interactionID: 'gdr-tap-spot',
      );
  }

  /// Los ornamentos solo aceptan cambios cuando el mapa ya arrancó.
  Future<void> _applyOrnaments() async {
    final map = _map;
    if (map == null) return;
    final bottom = _props.bottomInset + 6;
    try {
      await map.scaleBar.updateSettings(ScaleBarSettings(enabled: false));
      await map.compass.updateSettings(CompassSettings(enabled: false));
      await map.logo.updateSettings(
        LogoSettings(
          position: OrnamentPosition.BOTTOM_LEFT,
          marginLeft: 10,
          marginBottom: bottom,
        ),
      );
      // Sin enlaces externos dentro de la app para niños (plan §2.4).
      await map.attribution.updateSettings(
        AttributionSettings(
          position: OrnamentPosition.BOTTOM_LEFT,
          marginLeft: 96,
          marginBottom: bottom,
          clickable: false,
          iconColor: _argb(AppColors.textMuted),
        ),
      );
    } on Exception catch (error) {
      debugPrint('No se pudieron ajustar los ornamentos del mapa: $error');
    }
  }

  Future<void> _onStyleLoaded(StyleLoadedEventData _) async {
    final map = _map;
    if (map == null) return;
    try {
      await _applyOrnaments();
      await _skinBaseMap(map);
      await _addRivers(map);
      await _addSpots(map);
      _styleReady = true;
      await _applyState();
      if (_props.selectedSpotId case final id?) {
        focusSpot(id);
      } else if (_props.selectedRiverId case final id?) {
        focusRiver(id);
      } else {
        fitAll();
      }
    } on Exception catch (error) {
      debugPrint('No se pudo preparar el mapa: $error');
      if (mounted) setState(() => _failed = true);
    }
  }

  /// Acerca el estilo claro de Mapbox a la paleta del mapa esquemático.
  Future<void> _skinBaseMap(MapboxMap map) async {
    final layers = await map.getStyleLayers();
    for (final layer in layers.nonNulls) {
      final id = layer.id;
      Future<void> set(String property, Object value) =>
          map.setStyleLayerProperty(id, property, value);
      if (id == 'land') {
        await set('background-color', _hex(AppColors.mapLand));
      } else if (id == 'water') {
        await set('fill-color', '#D3EDF8');
      } else if (id == 'landuse' || id == 'national-park') {
        await set('fill-color', _hex(AppColors.mapGreen));
        await set('fill-opacity', 0.75);
      } else if (id.startsWith('waterway') || id.startsWith('poi')) {
        await set('visibility', 'none');
      } else if (id.startsWith('road-') && id.endsWith('-label')) {
        await set('text-color', _hex(AppColors.textMuted));
      } else if (id.startsWith('settlement')) {
        await set('text-color', _hex(AppColors.textMuted));
      }
    }
  }

  Future<void> _addRivers(MapboxMap map) async {
    final features = [
      for (final river in _props.scene.rivers)
        {
          'type': 'Feature',
          'properties': {'id': river.id, 'name': river.name},
          'geometry': {
            'type': 'MultiLineString',
            'coordinates': [
              for (final segment in river.segments)
                [
                  for (final point in segment) [point.lng, point.lat],
                ],
            ],
          },
        },
    ];
    await map.addSource(
      GeoJsonSource(
        id: _riversSource,
        data: jsonEncode({'type': 'FeatureCollection', 'features': features}),
      ),
    );
    final colorMatch = <Object>[
      'match',
      ['get', 'id'],
      for (final river in _props.scene.rivers) ...[river.id, _hex(river.color)],
      _hex(AppColors.teal),
    ];
    final width = <Object>[
      'interpolate',
      ['linear'],
      ['zoom'],
      11,
      2.5,
      14,
      5,
      17,
      9,
    ];
    await map.addLayer(
      LineLayer(
        id: _riverCasing,
        sourceId: _riversSource,
        lineCap: LineCap.ROUND,
        lineJoin: LineJoin.ROUND,
        lineColor: _argb(AppColors.surface),
        lineWidthExpression: <Object>[
          'interpolate',
          ['linear'],
          ['zoom'],
          11,
          4.5,
          14,
          8,
          17,
          13,
        ],
      ),
    );
    await map.addLayer(
      LineLayer(
        id: _riverLine,
        sourceId: _riversSource,
        lineCap: LineCap.ROUND,
        lineJoin: LineJoin.ROUND,
        lineColorExpression: colorMatch,
        lineWidthExpression: width,
      ),
    );
    await map.addLayer(
      LineLayer(
        id: _riverTouch,
        sourceId: _riversSource,
        lineWidth: 18,
        lineOpacity: 0.01,
        lineColor: _argb(AppColors.navy),
      ),
    );
    await map.addLayer(
      SymbolLayer(
        id: _riverLabel,
        sourceId: _riversSource,
        symbolPlacement: SymbolPlacement.LINE,
        textFieldExpression: <Object>[
          'upcase',
          ['get', 'name'],
        ],
        textFont: const ['DIN Pro Bold', 'Arial Unicode MS Bold'],
        textSize: 10.5,
        textLetterSpacing: 0.08,
        textColor: _argb(AppColors.teal),
        textHaloColor: _argb(AppColors.surface),
        textHaloWidth: 1.6,
        minZoom: 12.4,
      ),
    );
  }

  Future<void> _addSpots(MapboxMap map) async {
    final ratio = MediaQuery.devicePixelRatioOf(context);
    for (final spot in _props.scene.spots) {
      await map.addImage(
        'label-${spot.id}',
        ratio,
        await _labelImage(spot.label, ratio, selected: false),
      );
      await map.addImage(
        'label-selected-${spot.id}',
        ratio,
        await _labelImage(spot.label, ratio, selected: true),
      );
    }
    await map.addSource(
      GeoJsonSource(
        id: _spotsSource,
        data: jsonEncode({
          'type': 'FeatureCollection',
          'features': [
            for (final spot in _props.scene.spots)
              {
                'type': 'Feature',
                'properties': {'id': spot.id, 'label': spot.label},
                'geometry': {
                  'type': 'Point',
                  'coordinates': [spot.point.lng, spot.point.lat],
                },
              },
          ],
        }),
      ),
    );
    await map.addLayer(
      CircleLayer(
        id: _spotHalo,
        sourceId: _spotsSource,
        circleRadius: 26,
        circleColor: _argb(AppColors.lime),
        circleOpacity: 0.28,
        filter: _idEquals(''),
      ),
    );
    await map.addLayer(
      CircleLayer(
        id: _spotDot,
        sourceId: _spotsSource,
        circleRadius: 6.5,
        circleColor: _argb(AppColors.surface),
        circleStrokeColor: _argb(AppColors.navy),
        circleStrokeWidth: 2.5,
      ),
    );
    await map.addLayer(
      SymbolLayer(
        id: _spotLabel,
        sourceId: _spotsSource,
        iconImageExpression: <Object>[
          'concat',
          'label-',
          ['get', 'id'],
        ],
        iconAnchor: IconAnchor.LEFT,
        iconOffset: const [11.0, 0.0],
        iconPadding: 2,
      ),
    );
    await map.addLayer(
      CircleLayer(
        id: _spotSelected,
        sourceId: _spotsSource,
        circleRadius: 11,
        circleColor: _argb(AppColors.lime),
        circleStrokeColor: _argb(AppColors.navy),
        circleStrokeWidth: 2.5,
        filter: _idEquals(''),
      ),
    );
    await map.addLayer(
      SymbolLayer(
        id: _spotLabelSelected,
        sourceId: _spotsSource,
        iconImageExpression: <Object>[
          'concat',
          'label-selected-',
          ['get', 'id'],
        ],
        iconAnchor: IconAnchor.LEFT,
        iconOffset: const [17.0, 0.0],
        iconAllowOverlap: true,
        iconIgnorePlacement: true,
        filter: _idEquals(''),
      ),
    );
  }

  static List<Object> _idEquals(String id) => [
    '==',
    ['get', 'id'],
    id,
  ];

  /// Etiqueta en píldora con la tipografía de la app.
  Future<StyleImage> _labelImage(
    String label,
    double ratio, {
    required bool selected,
  }) async {
    final painter = TextPainter(
      text: TextSpan(
        text: label,
        style: AppText.chip.copyWith(
          fontSize: selected ? 11 : 10,
          color: selected ? AppColors.onDark : AppColors.navy,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final width = painter.width + 16;
    final height = painter.height + 9;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(ratio);
    final pill = RRect.fromRectAndRadius(
      Rect.fromLTWH(1, 1, width, height),
      Radius.circular(height / 2),
    );
    canvas
      ..drawRRect(
        pill.shift(const Offset(0, 1)),
        Paint()..color = AppColors.navy.withValues(alpha: 0.10),
      )
      ..drawRRect(
        pill,
        Paint()..color = selected ? AppColors.navy : AppColors.surface,
      );
    painter
      ..paint(canvas, const Offset(9, 5.5))
      ..dispose();
    final image = await recorder.endRecording().toImage(
      ((width + 2) * ratio).ceil(),
      ((height + 3) * ratio).ceil(),
    );
    final result = await StyleImage.fromImage(image);
    image.dispose();
    return result;
  }

  Future<void> _applyState() async {
    final map = _map;
    if (map == null || !_styleReady) return;
    final spot = _props.selectedSpotId ?? '';
    final river = _props.selectedRiverId;
    final emphasized = _props.emphasizedSpotIds;
    final isEmphasized = emphasized == null
        ? <Object>['literal', true]
        : <Object>[
            'in',
            ['get', 'id'],
            ['literal', emphasized.toList()],
          ];
    final dimmed = <Object>['case', isEmphasized, 1, 0.28];
    try {
      for (final layer in [_spotHalo, _spotSelected, _spotLabelSelected]) {
        await map.setStyleLayerProperty(layer, 'filter', _idEquals(spot));
      }
      await map.setStyleLayerProperty(_spotLabel, 'filter', <Object>[
        'all',
        [
          '!=',
          ['get', 'id'],
          spot,
        ],
        isEmphasized,
      ]);
      await map.setStyleLayerProperty(_spotDot, 'circle-opacity', dimmed);
      await map.setStyleLayerProperty(
        _spotDot,
        'circle-stroke-opacity',
        dimmed,
      );
      await map.setStyleLayerProperty(
        _riverLine,
        'line-opacity',
        river == null
            ? 1
            : <Object>[
                'case',
                [
                  '==',
                  ['get', 'id'],
                  river,
                ],
                1,
                0.35,
              ],
      );
    } on Exception catch (error) {
      debugPrint('No se pudo actualizar el mapa: $error');
    }
  }

  /// Parte visible del mapa: lo que queda libre sobre el panel inferior. En una
  /// pantalla baja con el panel abierto se conserva al menos una franja útil.
  MbxEdgeInsets get _focusPadding {
    const top = 56.0;
    const minVisibleHeight = 48.0;
    final height = context.size?.height ?? double.infinity;
    final bottom = math.min(
      _props.bottomInset + 40,
      math.max(0.0, height - top - minVisibleHeight),
    );
    return MbxEdgeInsets(top: top, left: 48, right: 64, bottom: bottom);
  }

  MapAnimationOptions? get _animation => MediaQuery.disableAnimationsOf(context)
      ? null
      : MapAnimationOptions(duration: 450);

  /// Encuadra [points] en la parte visible del mapa.
  Future<void> _fit(List<Point> points, {double? maxZoom}) async {
    final map = _map;
    if (map == null || points.isEmpty || !mounted) return;
    // El relleno va en la cámara: si se omite, Mapbox usa el que dejó la última
    // animación y el encuadre queda corrido.
    final padding = _focusPadding;
    final camera = await map.cameraForCoordinatesPadding(
      points,
      CameraOptions(padding: padding),
      MbxEdgeInsets(top: 16, left: 16, bottom: 16, right: 16),
      maxZoom,
      null,
    );
    if (!mounted) return;
    await map.easeTo(
      CameraOptions(center: camera.center, zoom: camera.zoom, padding: padding),
      _animation,
    );
  }

  static Point _point(double lng, double lat) =>
      Point(coordinates: Position(lng, lat));

  @override
  void zoomBy(double levels) {
    final map = _map;
    if (map == null) return;
    map.getCameraState().then((state) {
      if (!mounted) return;
      map.easeTo(
        CameraOptions(zoom: (state.zoom + levels).clamp(_minZoom, _maxZoom)),
        MapAnimationOptions(duration: 220),
      );
    });
  }

  @override
  void fitAll() => _fit([
    for (final spot in _props.scene.spots)
      _point(spot.point.lng, spot.point.lat),
  ]);

  @override
  void focusSpot(String spotId) {
    final map = _map;
    if (map == null) return;
    for (final spot in _props.scene.spots) {
      if (spot.id != spotId) continue;
      map.getCameraState().then((state) {
        if (!mounted) return;
        map.easeTo(
          CameraOptions(
            center: _point(spot.point.lng, spot.point.lat),
            zoom: state.zoom < 14 ? 14.2 : state.zoom,
            padding: _focusPadding,
          ),
          _animation,
        );
      });
      return;
    }
  }

  @override
  void focusRiver(String riverId) {
    for (final river in _props.scene.rivers) {
      if (river.id != riverId) continue;
      _fit([
        for (final segment in river.segments)
          for (final point in segment) _point(point.lng, point.lat),
      ]);
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) return SchematicRiverMap(props: _props);
    return MapWidget(
      key: const ValueKey('gdr-mapbox-map'),
      styleUri: MapboxStyles.LIGHT,
      viewport: CameraViewportState(
        center: _point(
          GeoBounds.cityCore.center.lng,
          GeoBounds.cityCore.center.lat,
        ),
        zoom: 12.2,
      ),
      onMapCreated: _onMapCreated,
      onStyleLoadedListener: _onStyleLoaded,
      onMapLoadErrorListener: (event) {
        // Solo un estilo que no carga impide usar el mapa; una tesela que
        // falla se reintenta sola.
        if (event.type == MapLoadErrorType.STYLE && !_styleReady && mounted) {
          debugPrint(
            'El estilo de Mapbox no cargó (token rechazado o sin conexión): '
            'se usa el esquemático.',
          );
          setState(() => _failed = true);
        }
      },
    );
  }
}
