import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/gdr_card.dart';
import '../../../../core/widgets/gdr_chip.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../domain/entities/report.dart';

IconData reportCategoryIcon(ReportCategory category) => switch (category) {
  ReportCategory.trash => AppIcons.pollution,
  ReportCategory.sewage => AppIcons.sewage,
  ReportCategory.debris => AppIcons.debris,
  ReportCategory.smell => AppIcons.smell,
  ReportCategory.flood => AppIcons.flood,
  ReportCategory.landslide => AppIcons.landslide,
};

/// Estado en texto, nunca solo en color (§12).
class ReportStatusChip extends StatelessWidget {
  const ReportStatusChip(this.status, {super.key, this.pending = false});

  final ReportStatus status;

  /// Todavía en el teléfono, esperando conexión.
  final bool pending;

  @override
  Widget build(BuildContext context) {
    if (pending) return const GdrChip('Por enviar', icon: AppIcons.clock);
    return GdrChip(
      status.label,
      variant: switch (status) {
        ReportStatus.resolved ||
        ReportStatus.approved => GdrChipVariant.success,
        ReportStatus.rejected => GdrChipVariant.locked,
        _ => GdrChipVariant.info,
      },
      icon: switch (status) {
        ReportStatus.resolved || ReportStatus.approved => AppIcons.checkCircle,
        _ => AppIcons.clock,
      },
    );
  }
}

/// Tarjeta de un reporte en "Mis reportes".
class ReportCard extends StatelessWidget {
  const ReportCard({super.key, required this.report, required this.onTap});

  final Report report;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GdrCard.compact(
      onTap: onTap,
      child: Row(
        children: [
          GdrIconBadge(icon: reportCategoryIcon(report.category)),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(report.category.label, style: AppText.titleTile),
                Text(
                  '${report.sectorName} · ${formatLongDate(report.createdAt)}',
                  style: AppText.helper,
                ),
                if (report.updatedAt case final updatedAt?)
                  Text(
                    'Actualizado el ${formatLongDate(updatedAt)}',
                    style: AppText.helper,
                  ),
                const SizedBox(height: AppSpace.xs),
                ReportStatusChip(report.status, pending: report.pending),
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
    );
  }
}

/// Cada cambio de estado con su fecha (ADR-0034): cierra el ciclo del
/// reporte, quien reporta ve qué pasó y cuándo.
class ReportHistoryList extends StatelessWidget {
  const ReportHistoryList(this.history, {super.key});

  final List<ReportStatusChange> history;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Historial', style: AppText.label),
        const SizedBox(height: AppSpace.xs),
        for (final step in history.reversed)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.xxs),
            child: Text(
              '${step.status.label} · ${formatLongDate(step.at)}',
              style: AppText.body,
            ),
          ),
      ],
    );
  }
}

/// Seguimiento Recibido → En revisión → Atendido (RF-07).
class ReportTimeline extends StatelessWidget {
  const ReportTimeline(this.status, {super.key, this.pending = false});

  final ReportStatus status;

  /// Todavía en el teléfono, esperando conexión.
  final bool pending;

  static const _steps = [
    (title: 'Recibido', detail: 'Tu reporte quedó guardado.'),
    (
      title: 'En revisión',
      detail: 'La moderación lo revisa antes de mostrarlo en el mapa.',
    ),
    (
      title: 'Atendido',
      detail: 'La comunidad o el municipio se ocupó del problema.',
    ),
  ];

  int get _current => switch (status) {
    ReportStatus.received => 0,
    ReportStatus.inReview || ReportStatus.approved => 1,
    ReportStatus.resolved => 2,
    ReportStatus.rejected => 1,
  };

  @override
  Widget build(BuildContext context) {
    if (pending) {
      return const InfoBox(
        title: 'Se enviará cuando haya internet',
        message:
            'Tu reporte quedó guardado en este teléfono. Lo mandamos solos '
            'apenas vuelva la conexión; no tienes que hacer nada.',
      );
    }
    if (status == ReportStatus.rejected) {
      return const InfoBox(
        title: 'No se publicó',
        message:
            'La moderación revisó tu reporte y no lo mostró en el mapa. ¡Gracias '
            'igual por estar atento al río!',
      );
    }
    return Column(
      children: [
        for (final (index, step) in _steps.indexed)
          _TimelineStep(
            title: step.title,
            detail: step.detail,
            done: index < _current,
            current: index == _current,
            last: index == _steps.length - 1,
          ),
      ],
    );
  }
}

class _TimelineStep extends StatelessWidget {
  const _TimelineStep({
    required this.title,
    required this.detail,
    required this.done,
    required this.current,
    required this.last,
  });

  final String title;
  final String detail;
  final bool done;
  final bool current;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final reached = done || current;
    final state = done
        ? 'hecho'
        : current
        ? 'paso actual'
        : 'pendiente';
    return Semantics(
      label: '$title, $state. $detail',
      child: ExcludeSemantics(
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Column(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: current
                          ? AppColors.lime
                          : done
                          ? AppColors.teal
                          : AppColors.surface,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: reached ? AppColors.teal : AppColors.border,
                        width: 2,
                      ),
                    ),
                    child: done
                        ? const Icon(
                            AppIcons.check,
                            size: 14,
                            color: AppColors.onDark,
                          )
                        : null,
                  ),
                  if (!last)
                    Expanded(
                      child: Container(
                        width: 2,
                        color: done ? AppColors.teal : AppColors.border,
                      ),
                    ),
                ],
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(bottom: last ? 0 : AppSpace.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        current ? '$title · Ahora' : title,
                        style: AppText.label.copyWith(
                          color: reached ? AppColors.navy : AppColors.textMuted,
                        ),
                      ),
                      Text(detail, style: AppText.helper),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
