import 'package:flutter/widgets.dart';

import '../domain/entities/report_category.dart';
import '../theme/app_icons.dart';

/// El ícono de cada categoría de reporte: en "Mis reportes" y en la capa de
/// reportes aprobados del mapa (ADR-0035).
IconData reportCategoryIcon(ReportCategory category) => switch (category) {
  ReportCategory.trash => AppIcons.pollution,
  ReportCategory.sewage => AppIcons.sewage,
  ReportCategory.debris => AppIcons.debris,
  ReportCategory.smell => AppIcons.smell,
  ReportCategory.flood => AppIcons.flood,
  ReportCategory.landslide => AppIcons.landslide,
};
