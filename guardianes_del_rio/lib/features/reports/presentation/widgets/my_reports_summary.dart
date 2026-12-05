import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/core_providers.dart';
import '../../../../core/domain/usecases/account_usecases.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/gdr_card.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/gdr_nav_list.dart';
import '../../../../core/widgets/section_title.dart';
import '../../domain/entities/my_reports_summary.dart';
import '../viewmodels/report_viewmodels.dart';
import 'report_widgets.dart';

// Resúmenes de "Mis reportes" para otras secciones (ADR-0036). Son de esta
// feature; Inicio y Perfil los reciben del router, así ninguna feature
// importa a otra (regla 4).

/// Si la sesión puede tener reportes: un invitado no reporta (ADR-0026).
bool _canReport(WidgetRef ref) =>
    ref.watch(accountAccessProvider(false)) != AccountAccess.guest;

/// Inicio: el estado del último reporte y cuántos esperan respuesta. Sin
/// reportes, una invitación corta a reportar. Mientras carga o si falla no
/// ocupa lugar: Inicio no se traba por esto.
class MyReportsSummaryCard extends ConsumerWidget {
  const MyReportsSummaryCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!_canReport(ref)) return const SizedBox.shrink();
    final summary = ref.watch(myReportsSummaryProvider).value;
    if (summary == null) return const SizedBox.shrink();
    final latest = summary.latest;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          'Mis reportes',
          count: summary.isEmpty ? null : _waitingLabel(summary),
        ),
        GdrCard(
          onTap: () => context.go(
            latest == null ? AppRoutes.newReport : AppRoutes.reports,
          ),
          child: Row(
            children: [
              const GdrIconBadge(icon: AppIcons.report),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: latest == null
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '¿Viste algo en el río?',
                            style: AppText.titleTile,
                          ),
                          Text(
                            'Avísanos desde un lugar seguro.',
                            style: AppText.helper,
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Tu último reporte', style: AppText.helper),
                          Text(
                            '${latest.category.label} en ${latest.sectorName}',
                            style: AppText.titleTile,
                          ),
                          Text(
                            formatLongDate(latest.createdAt),
                            style: AppText.helper,
                          ),
                          const SizedBox(height: AppSpace.xs),
                          ReportStatusChip(
                            latest.status,
                            pending: latest.pending,
                          ),
                        ],
                      ),
              ),
              const Icon(
                AppIcons.chevronRight,
                size: 20,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Perfil: cuántos reportes hizo y cuántos se aprobaron, y el acceso a la
/// lista. Un invitado no la ve.
class MyReportsProfileSection extends ConsumerWidget {
  const MyReportsProfileSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!_canReport(ref)) return const SizedBox.shrink();
    final summary = ref.watch(myReportsSummaryProvider).value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          'Mis reportes',
          count: summary == null || summary.isEmpty
              ? null
              : _waitingLabel(summary),
        ),
        if (summary != null && !summary.isEmpty) ...[
          GdrRow(
            children: [
              GdrMetric(
                value: '${summary.total}',
                label: summary.total == 1 ? 'enviado' : 'enviados',
              ),
              GdrMetric(
                value: '${summary.approved}',
                label: summary.approved == 1 ? 'aprobado' : 'aprobados',
              ),
            ],
          ),
          const SizedBox(height: AppSpace.md),
        ],
        GdrNavList(
          items: [
            GdrNavItem(
              label: 'Ver mis reportes',
              icon: AppIcons.report,
              onTap: () => context.go(AppRoutes.reports),
            ),
          ],
        ),
      ],
    );
  }
}

/// "2 esperan respuesta", o `null` si ninguno espera.
String? _waitingLabel(MyReportsSummary summary) => switch (summary.waiting) {
  0 => null,
  1 => '1 espera respuesta',
  final count => '$count esperan respuesta',
};
