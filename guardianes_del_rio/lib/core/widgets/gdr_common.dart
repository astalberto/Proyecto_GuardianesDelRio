import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'gdr_pressable.dart';

/// Contenedor de una pantalla: columna única, márgenes del estándar (§5.2) y
/// ancho limitado en tablets.
class GdrScreen extends StatelessWidget {
  const GdrScreen({
    super.key,
    required this.children,
    this.gap = AppSpace.block,
    this.padding = AppSpace.screenPadding,
  });

  final List<Widget> children;
  final double gap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSpace.maxContentWidth),
          child: ListView(
            padding: padding,
            children: [
              for (final (index, child) in children.indexed) ...[
                if (index > 0) SizedBox(height: gap),
                // Sin esto, el lector de pantalla junta todos los textos de
                // un bloque y su botón en un solo elemento.
                Semantics(explicitChildNodes: true, child: child),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Ícono dentro de un círculo (§7.1).
class GdrIconBadge extends StatelessWidget {
  const GdrIconBadge({
    super.key,
    required this.icon,
    this.size = 44,
    this.iconSize,
    this.background = AppColors.tint,
    this.foreground = AppColors.navy,
  });

  final IconData icon;
  final double size;
  final double? iconSize;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: background, shape: BoxShape.circle),
        child: Icon(icon, size: iconSize ?? size * 0.5, color: foreground),
      ),
    );
  }
}

/// Métrica: valor grande, unidad aparte y explicación en palabras (§2.3, §4.3).
class GdrMetric extends StatelessWidget {
  const GdrMetric({
    super.key,
    required this.value,
    required this.label,
    this.unit,
    this.onDark = false,
  });

  final String value;
  final String label;
  final String? unit;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final unit = this.unit;
    return Semantics(
      container: true,
      label: '$value${unit == null ? '' : ' $unit'}, $label',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.all(AppSpace.md),
          decoration: BoxDecoration(
            color: onDark ? AppColors.onNavySurface : AppColors.tint,
            borderRadius: AppRadius.brMd,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text.rich(
                TextSpan(
                  text: value,
                  style: AppText.titleSection.copyWith(
                    fontSize: 20,
                    height: 1.2,
                    color: onDark ? AppColors.lime : AppColors.navy,
                  ),
                  children: [
                    if (unit != null)
                      TextSpan(
                        text: ' $unit',
                        style: AppText.unit.copyWith(
                          color: onDark
                              ? AppColors.onDarkMuted
                              : AppColors.teal,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: AppText.helper.copyWith(
                  color: onDark ? AppColors.onDarkMuted : AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Reparte [children] en columnas iguales y de la misma altura, con el gap del
/// estándar (§5.2). Si alguno no cabe en su columna sin partir una palabra
/// (texto al 130 % dentro de una tarjeta, plan §2.1), los apila a lo ancho.
class GdrRow extends MultiChildRenderObjectWidget {
  const GdrRow({super.key, required super.children, this.gap = AppSpace.sm});

  final double gap;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderGdrRow(gap);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderGdrRow).gap = gap;
  }
}

final class _GdrRowParentData extends ContainerBoxParentData<RenderBox> {}

final class _RenderGdrRow extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _GdrRowParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _GdrRowParentData> {
  _RenderGdrRow(this._gap);

  double _gap;
  set gap(double value) {
    if (value == _gap) return;
    _gap = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _GdrRowParentData) {
      child.parentData = _GdrRowParentData();
    }
  }

  List<RenderBox> get _children => [
    for (var child = firstChild; child != null; child = childAfter(child))
      child,
  ];

  double get _gaps => _gap * (childCount - 1);

  /// El ancho de cada columna, o `null` si alguno no cabe en la suya y hay
  /// que apilarlos. Sin ancho máximo, la columna es la del más ancho.
  double? _columnFor(double width) {
    final children = _children;
    if (width.isInfinite) {
      return children.fold<double>(
        0,
        (widest, child) =>
            math.max(widest, child.getMaxIntrinsicWidth(double.infinity)),
      );
    }
    final column = (width - _gaps) / childCount;
    final fits = children.every(
      (child) => child.getMinIntrinsicWidth(double.infinity) <= column + 0.01,
    );
    return fits ? column : null;
  }

  double _rowHeight(double column) => _children.fold<double>(
    0,
    (tallest, child) => math.max(tallest, child.getMaxIntrinsicHeight(column)),
  );

  Size _layout(BoxConstraints constraints, {required bool dry}) {
    if (childCount == 0) return constraints.smallest;
    final width = constraints.maxWidth;
    final column = _columnFor(width);
    if (column != null) {
      final height = _rowHeight(column);
      var x = 0.0;
      for (final child in _children) {
        if (!dry) {
          child.layout(BoxConstraints.tight(Size(column, height)));
          (child.parentData! as _GdrRowParentData).offset = Offset(x, 0);
        }
        x += column + _gap;
      }
      return constraints.constrain(Size(x - _gap, height));
    }
    var y = 0.0;
    for (final (index, child) in _children.indexed) {
      if (index > 0) y += _gap;
      final childConstraints = BoxConstraints.tightFor(width: width);
      if (dry) {
        y += child.getDryLayout(childConstraints).height;
      } else {
        child.layout(childConstraints, parentUsesSize: true);
        (child.parentData! as _GdrRowParentData).offset = Offset(0, y);
        y += child.size.height;
      }
    }
    return constraints.constrain(Size(width, y));
  }

  @override
  void performLayout() => size = _layout(constraints, dry: false);

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _layout(constraints, dry: true);

  @override
  double computeMinIntrinsicWidth(double height) => _children.fold<double>(
    0,
    (widest, child) => math.max(widest, child.getMinIntrinsicWidth(height)),
  );

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _columnFor(double.infinity)! * childCount + _gaps;

  @override
  double computeMinIntrinsicHeight(double width) => _heightFor(width);

  @override
  double computeMaxIntrinsicHeight(double width) => _heightFor(width);

  double _heightFor(double width) {
    if (childCount == 0) return 0;
    final column = _columnFor(width);
    if (column != null) return _rowHeight(column);
    return _children.fold<double>(
      _gaps,
      (total, child) => total + child.getMaxIntrinsicHeight(width),
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}

enum InfoBoxTone { info, safety, success, warning, onDark }

/// Caja de información (§8.4). Los avisos de seguridad usan este componente
/// porque son de primer nivel, no notas al pie (§2.4).
class InfoBox extends StatelessWidget {
  const InfoBox({
    super.key,
    required this.message,
    this.title,
    this.tone = InfoBoxTone.info,
    this.icon,
  });

  final String message;
  final String? title;
  final InfoBoxTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (background, foreground, body, defaultIcon) = switch (tone) {
      InfoBoxTone.info => (
        AppColors.tint,
        AppColors.navy,
        AppColors.textBody,
        AppIcons.info,
      ),
      InfoBoxTone.safety => (
        AppColors.tint,
        AppColors.navy,
        AppColors.textBody,
        AppIcons.shield,
      ),
      InfoBoxTone.success => (
        AppColors.successBackground,
        AppColors.success,
        AppColors.textBody,
        AppIcons.checkCircle,
      ),
      InfoBoxTone.warning => (
        AppColors.warningBackground,
        AppColors.warning,
        AppColors.textBody,
        AppIcons.warning,
      ),
      InfoBoxTone.onDark => (
        AppColors.onNavySurface,
        AppColors.lime,
        AppColors.onDarkMuted,
        AppIcons.idea,
      ),
    };
    final title = this.title;
    return MergeSemantics(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpace.lg),
        decoration: BoxDecoration(
          color: background,
          borderRadius: AppRadius.brMd,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon ?? defaultIcon, size: 20, color: foreground),
            const SizedBox(width: AppSpace.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (title != null) ...[
                    Text(
                      title,
                      style: AppText.label.copyWith(color: foreground),
                    ),
                    const SizedBox(height: 3),
                  ],
                  Text(message, style: AppText.body.copyWith(color: body)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Nota al pie: fuentes, vistas de ejemplo y privacidad (§10).
class GdrFootnote extends StatelessWidget {
  const GdrFootnote(this.text, {super.key, this.textAlign = TextAlign.start});

  final String text;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    return Text(text, textAlign: textAlign, style: AppText.footnote);
  }
}

/// "Saber más": nivel 2 de lectura, plegado por defecto (plan §2.2).
class MoreInfo extends StatefulWidget {
  const MoreInfo({
    super.key,
    required this.child,
    this.title = 'Saber más',
    this.initiallyOpen = false,
  });

  final String title;
  final Widget child;
  final bool initiallyOpen;

  @override
  State<MoreInfo> createState() => _MoreInfoState();
}

class _MoreInfoState extends State<MoreInfo> {
  late var _open = widget.initiallyOpen;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion ? Duration.zero : AppMotion.standard;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          expanded: _open,
          child: GdrPressable(
            onTap: () => setState(() => _open = !_open),
            borderRadius: AppRadius.brMd,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      style: AppText.label.copyWith(color: AppColors.teal),
                    ),
                  ),
                  AnimatedRotation(
                    turns: _open ? 0.5 : 0,
                    duration: duration,
                    curve: AppMotion.easeOut,
                    child: const Icon(
                      AppIcons.chevronDown,
                      size: 18,
                      color: AppColors.teal,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: duration,
          curve: AppMotion.easeOut,
          alignment: Alignment.topCenter,
          child: _open
              ? Padding(
                  padding: const EdgeInsets.only(top: AppSpace.xxs),
                  child: widget.child,
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}
