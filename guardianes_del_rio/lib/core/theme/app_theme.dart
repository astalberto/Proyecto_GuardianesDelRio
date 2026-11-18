import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

/// Tema de la app: traduce los tokens del estándar a Material para que los
/// widgets del framework (diálogos, indicadores, foco) hablen el mismo idioma.
abstract final class AppTheme {
  static const _colorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.navy,
    onPrimary: AppColors.onDark,
    primaryContainer: AppColors.tint,
    onPrimaryContainer: AppColors.navy,
    secondary: AppColors.teal,
    onSecondary: AppColors.onDark,
    secondaryContainer: AppColors.tint,
    onSecondaryContainer: AppColors.navy,
    tertiary: AppColors.lime,
    onTertiary: AppColors.navyDeep,
    error: AppColors.errorSoft,
    onError: AppColors.onDark,
    surface: AppColors.surface,
    onSurface: AppColors.textBody,
    onSurfaceVariant: AppColors.textMuted,
    outline: AppColors.border,
    outlineVariant: AppColors.border,
  );

  static final light = ThemeData(
    useMaterial3: true,
    colorScheme: _colorScheme,
    fontFamily: AppText.fontFamily,
    scaffoldBackgroundColor: AppColors.background,
    splashFactory: NoSplash.splashFactory,
    highlightColor: AppColors.navy.withValues(alpha: 0.06),
    focusColor: AppColors.teal.withValues(alpha: 0.16),
    hoverColor: AppColors.navy.withValues(alpha: 0.04),
    dividerColor: AppColors.border,
    textTheme: TextTheme(
      displaySmall: AppText.hero,
      headlineSmall: AppText.titlePage,
      titleLarge: AppText.titleCard,
      titleMedium: AppText.titleSection,
      titleSmall: AppText.titleTile,
      bodyLarge: AppText.reading,
      bodyMedium: AppText.body,
      bodySmall: AppText.helper,
      labelLarge: AppText.button,
      labelMedium: AppText.label,
      labelSmall: AppText.overline,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.teal,
      linearTrackColor: AppColors.border,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: AppColors.border,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.screen),
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.navyDeep,
      contentTextStyle: AppText.body.copyWith(color: AppColors.onDark),
      behavior: SnackBarBehavior.floating,
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.brMd),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),
  );

  /// Barras del sistema sobre fondos claros, como casi toda la app.
  static const systemOverlayLight = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: AppColors.surface,
    systemNavigationBarIconBrightness: Brightness.dark,
  );

  /// Barras del sistema sobre la bienvenida (ilustración y panel navy).
  static const systemOverlayDark = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: AppColors.navyDeep,
    systemNavigationBarIconBrightness: Brightness.light,
  );
}
