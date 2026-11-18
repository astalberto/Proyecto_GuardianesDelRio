import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Escala de espaciado del estándar (§5.1).
abstract final class AppSpace {
  static const xxs = 4.0;
  static const xs = 8.0;
  static const sm = 10.0;
  static const md = 12.0;
  static const lg = 14.0;
  static const xl = 18.0;
  static const xxl = 20.0;
  static const xxxl = 24.0;

  /// Margen lateral de pantalla (§5.2).
  static const screen = xxl;

  /// Separación entre bloques de contenido (§5.2).
  static const block = xxl;

  /// Padding del contenido de una pantalla (§5.2).
  static const screenPadding = EdgeInsets.fromLTRB(screen, 16, screen, xxxl);

  /// Ancho máximo de la columna en tablets (plan §2.5).
  static const maxContentWidth = 520.0;
}

/// Radios del estándar (§6.1).
abstract final class AppRadius {
  static const xs = 5.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 20.0;
  static const screen = 28.0;
  static const pill = 999.0;

  static const brMd = BorderRadius.all(Radius.circular(md));
  static const brLg = BorderRadius.all(Radius.circular(lg));
  static const brXl = BorderRadius.all(Radius.circular(xl));
  static const brPill = BorderRadius.all(Radius.circular(pill));
}

/// Único nivel de sombra del estándar: suave, difusa y de baja opacidad (§6.3).
abstract final class AppShadow {
  static const card = [
    BoxShadow(color: Color(0x1200376F), blurRadius: 18, offset: Offset(0, 6)),
  ];
}

/// Movimiento: corto, con salida rápida. Siempre se omite con "reducir
/// movimiento" (plan §2.1).
abstract final class AppMotion {
  static const press = Duration(milliseconds: 120);
  static const fast = Duration(milliseconds: 180);
  static const standard = Duration(milliseconds: 260);
  static const easeOut = Cubic(0.23, 1, 0.32, 1);
}

/// Bordes frecuentes (§6.2).
abstract final class AppBorders {
  static final standard = Border.all(color: AppColors.border);
  static final selected = Border.all(color: AppColors.teal, width: 1.5);
}
