import 'package:flutter/material.dart';

/// Colores del estándar de diseño (§3), tomados del archivo de Figma.
///
/// La UI no usa colores fuera de este archivo: si hace falta uno nuevo, entra
/// como enmienda al estándar (§16).
abstract final class AppColors {
  // Marca (§3.1)
  static const navy = Color(0xFF00376F);
  static const navyDeep = Color(0xFF0D2B52);
  static const lime = Color(0xFFC2F42F);
  static const teal = Color(0xFF006781);

  // Agua (§3.1, §7.3): solo para ríos y datos hídricos.
  static const riverMalacatos = Color(0xFF4ED2FE);
  static const riverZamora = Color(0xFF1D6FA5);
  static const riverJipiro = teal;

  // Neutros y superficies (§3.2)
  static const background = Color(0xFFF7FAFD);
  static const surface = Color(0xFFFFFFFF);
  static const tint = Color(0xFFE9F6FC);
  static const border = Color(0xFFDFE8EF);

  // Texto (§3.2)
  static const textPrimary = navy;
  static const textBody = Color(0xFF142D43);
  static const textMuted = Color(0xFF64748B);
  static const onDark = Color(0xFFFFFFFF);
  static const onDarkMuted = Color(0xFFBED8EB);

  // Superficies sobre fondos oscuros, medidas en el wireframe.
  static const onNavySurface = Color(0xFF245383);
  static const onNavyDeepSurface = Color(0xFF19365B);

  // Estados (§3.3)
  static const successBackground = Color(0xFFECFDF5);
  static const success = Color(0xFF08795D);
  static const warningBackground = Color(0xFFFFFBEB);
  static const warning = Color(0xFF92400E);
  static const lockedBackground = border;
  static const locked = textMuted;
  static const errorSoftBackground = Color(0xFFFFF4ED);
  static const errorSoft = Color(0xFFB4470F);

  /// Umbral de un gráfico (§3.3, «Límite de alerta»): siempre en línea
  /// discontinua y con su nombre escrito. El estándar pide naranja sin decir
  /// cuál; es el mismo de [errorSoft] (enmienda E-09).
  static const threshold = errorSoft;

  // Mapa esquemático (§7.3), medidos en el wireframe.
  static const mapLand = Color(0xFFEEF5FA);
  static const mapGrid = Color(0xFFE0E9F0);
  static const mapGreen = Color(0xFFE2F3DA);
}
