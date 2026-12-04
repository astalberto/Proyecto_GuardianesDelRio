import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Superficie tocable de la app: responde al dedo con una leve reducción
/// (omitida con "reducir movimiento") y expone el foco y las acciones de
/// accesibilidad de [InkWell].
class GdrPressable extends StatefulWidget {
  const GdrPressable({
    super.key,
    required this.child,
    required this.onTap,
    this.decoration,
    this.borderRadius = AppRadius.brXl,
    this.pressedScale = 0.98,
    this.semanticLabel,
    this.selected,
  });

  final Widget child;
  final VoidCallback? onTap;
  final BoxDecoration? decoration;
  final BorderRadius borderRadius;
  final double pressedScale;
  final String? semanticLabel;
  final bool? selected;

  @override
  State<GdrPressable> createState() => _GdrPressableState();
}

class _GdrPressableState extends State<GdrPressable> {
  var _pressed = false;

  void _setPressed(bool value) {
    if (value != _pressed) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final decoration = widget.decoration;
    // La decoración va por fuera del Material: con `Ink`, el Material recorta
    // lo que sale de sus límites y la sombra (§6.3) quedaba cortada en un
    // rectángulo, con esquinas grises alrededor de las formas redondeadas. El
    // resaltado del InkWell se sigue pintando encima del fondo, con su radio.
    final Widget surface = Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: widget.onTap,
        onHighlightChanged: _setPressed,
        borderRadius: widget.borderRadius,
        customBorder: decoration?.shape == BoxShape.circle
            ? const CircleBorder()
            : null,
        highlightColor: AppColors.navy.withValues(alpha: 0.05),
        child: widget.child,
      ),
    );
    return Semantics(
      button: true,
      enabled: widget.onTap != null,
      selected: widget.selected,
      label: widget.semanticLabel,
      child: AnimatedScale(
        scale: _pressed && !reduceMotion ? widget.pressedScale : 1,
        duration: AppMotion.press,
        curve: AppMotion.easeOut,
        child: decoration == null
            ? surface
            : DecoratedBox(decoration: decoration, child: surface),
      ),
    );
  }
}
