import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Escala tipográfica del estándar (§4.2), con Plus Jakarta Sans como familia
/// única. Los nombres siguen los tokens `type.*`.
abstract final class AppText {
  static const fontFamily = 'PlusJakartaSans';

  static const _base = TextStyle(
    fontFamily: fontFamily,
    color: AppColors.textPrimary,
    leadingDistribution: TextLeadingDistribution.even,
  );

  static double _tracking(double size, double percent) => size * percent / 100;

  static final display = _base.copyWith(
    fontSize: 44,
    fontWeight: FontWeight.w800,
    height: 1.05,
  );
  static final hero = _base.copyWith(
    fontSize: 34,
    fontWeight: FontWeight.w800,
    height: 1.15,
    letterSpacing: _tracking(34, -0.8),
  );
  static final titlePage = _base.copyWith(
    fontSize: 27,
    fontWeight: FontWeight.w800,
    height: 1.15,
    letterSpacing: _tracking(27, -0.8),
  );
  static final titleFeature = _base.copyWith(
    fontSize: 23,
    fontWeight: FontWeight.w800,
    height: 1.3,
  );
  static final titleCard = _base.copyWith(
    fontSize: 19,
    fontWeight: FontWeight.w800,
    height: 1.35,
  );
  static final titleSection = _base.copyWith(
    fontSize: 18,
    fontWeight: FontWeight.w800,
    height: 1.35,
  );
  static final titleTile = _base.copyWith(
    fontSize: 16,
    fontWeight: FontWeight.w800,
    height: 1.35,
  );
  static final bodyLead = _base.copyWith(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.45,
    color: AppColors.textMuted,
  );

  /// Lectura larga para niños y jóvenes (propuesta D4 del plan).
  static final reading = _base.copyWith(
    fontSize: 16,
    fontWeight: FontWeight.w500,
    height: 1.5,
    color: AppColors.textBody,
  );
  static final button = _base.copyWith(
    fontSize: 14,
    fontWeight: FontWeight.w800,
    height: 1.3,
  );
  static final unit = _base.copyWith(fontSize: 13, fontWeight: FontWeight.w700);
  static final body = _base.copyWith(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 1.45,
    color: AppColors.textMuted,
  );
  static final label = _base.copyWith(
    fontSize: 12,
    fontWeight: FontWeight.w800,
    height: 1.45,
  );

  /// Enlace de regreso: del tamaño de un botón (enmienda E-05), porque a 12
  /// se perdía bajo el título de 27.
  static final linkBack = _base.copyWith(
    fontSize: 14,
    fontWeight: FontWeight.w800,
    height: 1.3,
    color: AppColors.teal,
  );
  static final chip = _base.copyWith(
    fontSize: 11,
    fontWeight: FontWeight.w800,
    height: 1.2,
  );
  static final helper = _base.copyWith(
    fontSize: 11,
    fontWeight: FontWeight.w500,
    height: 1.45,
    color: AppColors.textMuted,
  );
  static final overline = _base.copyWith(
    fontSize: 10,
    fontWeight: FontWeight.w800,
    letterSpacing: _tracking(10, 1.2),
    color: AppColors.teal,
  );
  static final nav = _base.copyWith(fontSize: 10, fontWeight: FontWeight.w600);
  static final navActive = _base.copyWith(
    fontSize: 10,
    fontWeight: FontWeight.w800,
  );
  static final footnote = _base.copyWith(
    fontSize: 10,
    fontWeight: FontWeight.w500,
    height: 1.45,
    color: AppColors.textMuted,
  );
}
