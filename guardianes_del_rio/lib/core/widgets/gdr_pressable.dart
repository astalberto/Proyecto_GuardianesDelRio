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
    final inkWell = InkWell(
      onTap: widget.onTap,
      onHighlightChanged: _setPressed,
      borderRadius: widget.borderRadius,
      highlightColor: AppColors.navy.withValues(alpha: 0.05),
      child: widget.child,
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
        child: Material(
          type: MaterialType.transparency,
          child: decoration == null
              ? inkWell
              : Ink(decoration: decoration, child: inkWell),
        ),
      ),
    );
  }
}
