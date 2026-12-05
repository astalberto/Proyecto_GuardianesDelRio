import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/core_providers.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_card.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/report.dart';
import '../viewmodels/report_viewmodels.dart';
import '../widgets/report_widgets.dart';

/// Qué pasa con el reporte: en el modo servidor lo revisa la moderación; en
/// el modo local se queda en el teléfono (ADR-0016, ADR-0025).
class _ModerationNote extends ConsumerWidget {
  const _ModerationNote();

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(serverProgressProvider)
      ? const InfoBox(
          title: 'Qué pasa con tu reporte',
          message:
              'El equipo de moderación revisa cada reporte antes de mostrarlo '
              'en el mapa. En el mapa nunca aparece quién lo envió.',
        )
      : const InfoBox(
          title: 'Versión sin servidor',
          message:
              'En esta versión tus reportes se guardan solo en tu teléfono. '
              'Con el servidor, la moderación los revisa y los aprobados '
              'aparecen en el mapa.',
        );
}

/// Confirmación de envío (patrón Resultado / Confirmación, estándar §9).
class ReportConfirmationScreen extends ConsumerWidget {
  const ReportConfirmationScreen({super.key, this.reportId});

  final String? reportId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reports = ref.watch(myReportsViewModelProvider);
    return GdrScreen(
      children: [
        const ScreenHeader(
          backLabel: 'Reportar',
          backLocation: AppRoutes.reports,
          overline: 'Reportes',
          title: 'Confirmación',
        ),
        AsyncValueView(
          value: reports,
          onRetry: () => ref.invalidate(myReportsViewModelProvider),
          exitLabel: 'Volver a Reportar',
          exitLocation: AppRoutes.reports,
          data: (reports) => switch (_find(reports, reportId)) {
            final report? => _Confirmation(report),
            null => const EmptyView(
              title: 'No encontramos ese reporte',
              message: 'Puedes revisar todos tus reportes en su lista.',
              actionLabel: 'Ver mis reportes',
              actionLocation: AppRoutes.reports,
            ),
          },
        ),
      ],
    );
  }
}

class _Confirmation extends StatelessWidget {
  const _Confirmation(this.report);

  final Report report;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GdrCard.hero(
          child: Column(
            children: [
              const GdrIconBadge(
                icon: AppIcons.reportDone,
                size: 64,
                background: AppColors.lime,
              ),
              const SizedBox(height: AppSpace.md),
              Semantics(
                header: true,
                child: Text(
                  '¡Gracias por cuidar el río!',
                  textAlign: TextAlign.center,
                  style: AppText.titleFeature.copyWith(color: AppColors.onDark),
                ),
              ),
              const SizedBox(height: AppSpace.xs),
              Text(
                '${report.category.label} en ${report.sectorName}',
                textAlign: TextAlign.center,
                style: AppText.bodyLead.copyWith(color: AppColors.onDarkMuted),
              ),
              const SizedBox(height: AppSpace.md),
              ReportStatusChip(report.status, pending: report.pending),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.block),
        GdrCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Qué sigue', style: AppText.titleTile),
              const SizedBox(height: AppSpace.md),
              ReportTimeline(report.status, pending: report.pending),
              if (!report.pending && report.history.isNotEmpty) ...[
                const SizedBox(height: AppSpace.md),
                ReportHistoryList(report.history),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpace.block),
        const _ModerationNote(),
        const SizedBox(height: AppSpace.block),
        GdrButton(
          label: 'Ver mis reportes',
          arrow: true,
          onPressed: () => context.go(AppRoutes.reports),
        ),
        const SizedBox(height: AppSpace.md),
        GdrButton.secondary(
          label: 'Ver el mapa',
          onPressed: () => context.go(AppRoutes.map),
        ),
      ],
    );
  }
}

/// Reportar: raíz del botón central de la barra (ADR-0037). Arriba, hacer
/// un reporte nuevo; abajo, "Mis reportes" con el estado de cada uno, del más
/// nuevo al más viejo (RF-07).
class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reports = ref.watch(myReportsViewModelProvider);
    return GdrScreen(
      children: [
        const ScreenHeader(
          overline: 'Cuida el río',
          title: 'Reportar',
          description:
              'Avisa de basura, agua sucia u otro problema en el río, y sigue '
              'qué pasa con cada aviso.',
        ),
        GdrButton(
          label: 'Nuevo reporte',
          icon: AppIcons.report,
          onPressed: () => context.go(AppRoutes.newReport),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionTitle(
              'Mis reportes',
              count: switch (reports.value?.length) {
                null || 0 => null,
                1 => '1 reporte',
                final count => '$count reportes',
              },
            ),
            AsyncValueView(
              value: reports,
              onRetry: () => ref.invalidate(myReportsViewModelProvider),
              data: (reports) => reports.isEmpty
                  ? const EmptyView(
                      title: 'Todavía no hiciste reportes',
                      message:
                          'Si ves basura o agua sucia en el río, avísanos '
                          'desde un lugar seguro.',
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (index, report) in reports.indexed) ...[
                          if (index > 0) const SizedBox(height: AppSpace.sm),
                          ReportCard(
                            report: report,
                            onTap: () =>
                                context.go(AppRoutes.report(report.id)),
                          ),
                        ],
                      ],
                    ),
            ),
          ],
        ),
        const _ModerationNote(),
      ],
    );
  }
}

/// Detalle de un reporte con su seguimiento.
class ReportDetailScreen extends ConsumerWidget {
  const ReportDetailScreen({super.key, required this.reportId});

  final String reportId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reports = ref.watch(myReportsViewModelProvider);
    return GdrScreen(
      children: [
        const ScreenHeader(
          backLabel: 'Mis reportes',
          backLocation: AppRoutes.reports,
          overline: 'Reportes',
          title: 'Detalle de reporte',
        ),
        AsyncValueView(
          value: reports,
          onRetry: () => ref.invalidate(myReportsViewModelProvider),
          exitLabel: 'Ver mis reportes',
          exitLocation: AppRoutes.reports,
          data: (reports) => switch (_find(reports, reportId)) {
            final report? => _Detail(report),
            null => ErrorView(
              error: NotFoundFailure(reportId),
              exitLabel: 'Ver mis reportes',
              exitLocation: AppRoutes.reports,
            ),
          },
        ),
      ],
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail(this.report);

  final Report report;

  @override
  Widget build(BuildContext context) {
    final description = report.description;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GdrCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  GdrIconBadge(icon: reportCategoryIcon(report.category)),
                  const SizedBox(width: AppSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(report.category.label, style: AppText.titleCard),
                        Text(
                          '${report.sectorName} · '
                          '${formatLongDate(report.createdAt)}',
                          style: AppText.helper,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (description != null) ...[
                const SizedBox(height: AppSpace.md),
                Text(
                  description,
                  style: AppText.body.copyWith(color: AppColors.textBody),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpace.block),
        GdrCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('Seguimiento', style: AppText.titleTile),
                  ),
                  ReportStatusChip(report.status, pending: report.pending),
                ],
              ),
              const SizedBox(height: AppSpace.md),
              ReportTimeline(report.status, pending: report.pending),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.block),
        const _ModerationNote(),
        const SizedBox(height: AppSpace.block),
        GdrButton.secondary(
          label: 'Ver el sector',
          arrow: true,
          onPressed: () => context.go(AppRoutes.sector(report.sectorId)),
        ),
      ],
    );
  }
}

Report? _find(List<Report> reports, String? id) {
  for (final report in reports) {
    if (report.id == id) return report;
  }
  return null;
}
