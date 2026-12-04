import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_card.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/gdr_form.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/admin_entities.dart';
import '../viewmodels/admin_viewmodels.dart';
import '../widgets/admin_widgets.dart';

/// Todos los reportes, con quién los hizo, y la opción de moderarlos
/// (ADR-0030) o eliminarlos.
class AdminReportsScreen extends StatefulWidget {
  const AdminReportsScreen({super.key});

  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen> {
  /// `null`: todos los estados.
  String? _status;

  @override
  Widget build(BuildContext context) {
    return GdrScreen(
      children: [
        const ScreenHeader(
          overline: 'Administración',
          title: 'Reportes',
          backLabel: 'Panel',
          backLocation: AppRoutes.admin,
        ),
        AdminGate(
          builder: (context) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: AppSpace.xs,
                runSpacing: AppSpace.xs,
                children: [
                  GdrChoicePill(
                    label: 'Todos',
                    selected: _status == null,
                    onTap: () => setState(() => _status = null),
                  ),
                  for (final status in reportStatuses)
                    GdrChoicePill(
                      label: reportStatusLabel(status),
                      selected: _status == status,
                      onTap: () => setState(() => _status = status),
                    ),
                ],
              ),
              const SizedBox(height: AppSpace.block),
              _ReportList(status: _status),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReportList extends ConsumerWidget {
  const _ReportList({required this.status});

  final String? status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = adminReportsViewModelProvider(status);
    return AsyncValueView(
      value: ref.watch(provider),
      onRetry: () => ref.invalidate(provider),
      data: (reports) => reports.isEmpty
          ? const EmptyView(
              title: 'No hay reportes',
              message: 'Cuando alguien reporte algo, aparecerá aquí.',
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  reports.length == 1
                      ? '1 reporte'
                      : '${reports.length} reportes',
                  style: AppText.helper,
                ),
                const SizedBox(height: AppSpace.sm),
                for (final report in reports) ...[
                  _ReportCard(report: report, status: status),
                  const SizedBox(height: AppSpace.md),
                ],
              ],
            ),
    );
  }
}

class _ReportCard extends ConsumerWidget {
  const _ReportCard({required this.report, required this.status});

  final AdminReport report;
  final String? status;

  Future<void> _moderate(BuildContext context, WidgetRef ref) async {
    final chosen = await chooseReportStatus(context, report.status);
    if (chosen == null || !context.mounted) return;
    final label = reportStatusLabel(chosen);
    final confirmed = await confirmAdminAction(
      context,
      title: '¿Marcar como "$label"?',
      message:
          '${reportCategoryLabel(report.category)} en el sector '
          '${report.sectorId}. ${moderationConsequence(chosen)}',
      confirmLabel: 'Marcar como "$label"',
    );
    if (!confirmed || !context.mounted) return;
    final failure = await ref
        .read(adminReportsViewModelProvider(status).notifier)
        .moderate(report.id, chosen);
    if (!context.mounted) return;
    if (failure != null) {
      showAdminFailure(context, failure, 'No se pudo cambiar el estado.');
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Reporte marcado como "$label".')));
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final confirmed = await confirmAdminAction(
      context,
      title: '¿Eliminar este reporte?',
      message:
          '${reportCategoryLabel(report.category)} en el sector '
          '${report.sectorId}. Se borra para siempre y quien lo hizo ya no lo '
          'verá en "Mis reportes".',
      confirmLabel: 'Eliminar reporte',
    );
    if (!confirmed || !context.mounted) return;
    final failure = await ref
        .read(adminReportsViewModelProvider(status).notifier)
        .delete(report.id);
    if (failure != null && context.mounted) {
      showAdminFailure(context, failure, 'No se pudo eliminar.');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final description = report.description;
    final photo = report.photoUrl;
    return GdrCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  reportCategoryLabel(report.category),
                  style: AppText.titleTile,
                ),
              ),
              AdminStatusChip(report.status),
            ],
          ),
          const SizedBox(height: AppSpace.xxs),
          Text(
            'Sector ${report.sectorId} · ${formatLongDate(report.createdAt)}',
            style: AppText.helper,
          ),
          if (description != null) ...[
            const SizedBox(height: AppSpace.sm),
            Text(description, style: AppText.body),
          ],
          if (photo != null) ...[
            const SizedBox(height: AppSpace.sm),
            ClipRRect(
              borderRadius: AppRadius.brMd,
              child: Image.network(
                photo.toString(),
                height: 180,
                width: double.infinity,
                fit: BoxFit.cover,
                cacheWidth: 720,
                semanticLabel: 'Foto del reporte',
                errorBuilder: (_, _, _) =>
                    Text('No se pudo cargar la foto.', style: AppText.helper),
              ),
            ),
          ],
          const SizedBox(height: AppSpace.sm),
          Text(
            'Cuenta: ${report.uid}',
            style: AppText.helper.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: AppSpace.md),
          GdrButton.secondary(
            label: 'Cambiar estado',
            onPressed: () => _moderate(context, ref),
          ),
          const SizedBox(height: AppSpace.sm),
          GdrTextLink(
            label: 'Eliminar reporte',
            color: AppColors.textMuted,
            onPressed: () => _delete(context, ref),
          ),
        ],
      ),
    );
  }
}
