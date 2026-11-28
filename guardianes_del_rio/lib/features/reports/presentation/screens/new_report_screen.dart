import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/domain/entities/sector.dart';
import '../../../../core/domain/entities/zone.dart';
import '../../../../core/core_providers.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_chip.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/gdr_form.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/report.dart';
import '../../domain/usecases/report_usecases.dart';
import '../viewmodels/report_viewmodels.dart';
import '../widgets/report_widgets.dart';

/// Nuevo reporte (RF-07, patrón Formulario, estándar §9): la caja de
/// seguridad va primero, la ubicación es el sector (no el GPS) y se dice qué
/// datos no se guardan.
class NewReportScreen extends ConsumerWidget {
  const NewReportScreen({super.key, this.initialSectorId});

  final String? initialSectorId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final form = ref.watch(newReportViewModelProvider(initialSectorId));
    return GdrScreen(
      children: [
        const ScreenHeader(
          backLabel: 'Mapa de cuencas',
          backLocation: AppRoutes.map,
          overline: 'Reportes',
          title: 'Nuevo reporte',
          description:
              'Avisa de un problema en el río. La moderación lo revisa antes de '
              'mostrarlo a otros.',
        ),
        AsyncValueView(
          value: form,
          onRetry: () =>
              ref.invalidate(newReportViewModelProvider(initialSectorId)),
          exitLabel: 'Volver al mapa',
          exitLocation: AppRoutes.map,
          data: (state) =>
              _ReportForm(initialSectorId: initialSectorId, state: state),
        ),
      ],
    );
  }
}

class _ReportForm extends ConsumerStatefulWidget {
  const _ReportForm({required this.initialSectorId, required this.state});

  final String? initialSectorId;
  final NewReportState state;

  @override
  ConsumerState<_ReportForm> createState() => _ReportFormState();
}

class _ReportFormState extends ConsumerState<_ReportForm> {
  late final _description = TextEditingController(
    text: widget.state.description,
  );

  NewReportViewModel get _viewModel =>
      ref.read(newReportViewModelProvider(widget.initialSectorId).notifier);

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final report = await _viewModel.submit();
    if (!mounted) return;
    if (report != null) {
      context.go(AppRoutes.reportConfirmationFor(report.id));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No pudimos guardar tu reporte. Inténtalo otra vez en un momento.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Align(
          alignment: Alignment.centerLeft,
          child: GdrChip('Borrador', icon: AppIcons.reports),
        ),
        const SizedBox(height: AppSpace.md),
        const InfoBox(
          tone: InfoBoxTone.safety,
          title: 'Primero, tu seguridad',
          message:
              'Reporta desde un lugar seguro. No toques la basura ni te '
              'acerques al agua, y nunca fotografíes a personas.',
        ),
        const SizedBox(height: AppSpace.block),
        const GdrFieldLabel('¿Qué viste?'),
        Wrap(
          spacing: AppSpace.xs,
          runSpacing: AppSpace.xs,
          children: [
            for (final category in ReportCategory.values)
              GdrChoicePill(
                label: category.label,
                icon: reportCategoryIcon(category),
                selected: state.category == category,
                onTap: () => _viewModel.selectCategory(category),
              ),
          ],
        ),
        const SizedBox(height: AppSpace.block),
        const GdrFieldLabel(
          '¿Dónde lo viste?',
          help: 'Elige el sector más cercano. No usamos tu ubicación.',
        ),
        for (final zone in Zone.values)
          if (state.sectors.where((sector) => sector.zone == zone).toList()
              case final sectors when sectors.isNotEmpty)
            _ZoneSectors(
              zone: zone,
              sectors: sectors,
              selectedId: state.sectorId,
              onSelect: _viewModel.selectSector,
            ),
        const SizedBox(height: AppSpace.xs),
        const GdrFieldLabel('Cuéntanos más', required: false),
        TextField(
          controller: _description,
          minLines: 3,
          maxLines: 5,
          maxLength: maxReportDescription,
          textCapitalization: TextCapitalization.sentences,
          style: AppText.body.copyWith(fontSize: 14),
          decoration: gdrInputDecoration(
            hint: 'Por ejemplo: hay bolsas de basura junto al puente.',
          ),
          onChanged: _viewModel.setDescription,
        ),
        const SizedBox(height: AppSpace.md),
        const GdrFieldLabel('Foto', required: false),
        const GdrUploadZone(
          icon: AppIcons.sparkles,
          title: 'Muy pronto podrás agregar una foto',
          helper:
              'Llegará con el servidor de reportes. Nunca fotografíes a '
              'personas.',
        ),
        const SizedBox(height: AppSpace.block),
        GdrCheckbox(
          value: state.safetyConfirmed,
          onChanged: _viewModel.setSafetyConfirmed,
          label: 'Estoy en un lugar seguro.',
        ),
        const SizedBox(height: AppSpace.md),
        GdrButton(
          label: state.submitting ? 'Enviando…' : 'Enviar reporte',
          icon: AppIcons.report,
          onPressed: state.canSubmit ? _submit : null,
        ),
        if (!state.canSubmit && !state.submitting) ...[
          const SizedBox(height: AppSpace.xs),
          Text(
            'Para enviar, elige qué viste y dónde, y confirma que estás '
            'seguro.',
            textAlign: TextAlign.center,
            style: AppText.helper,
          ),
        ],
        const SizedBox(height: AppSpace.block),
        GdrFootnote(
          ref.watch(serverProgressProvider)
              ? 'Tu privacidad: no guardamos tu nombre, tu correo ni tu '
                    'ubicación exacta; solo el sector que elegiste. Nadie más '
                    've quién envió el reporte.'
              : 'Tu privacidad: no guardamos tu nombre, tu foto ni tu '
                    'ubicación exacta; solo el sector que elegiste. En esta '
                    'versión sin servidor el reporte se guarda en tu teléfono.',
        ),
      ],
    );
  }
}

class _ZoneSectors extends StatelessWidget {
  const _ZoneSectors({
    required this.zone,
    required this.sectors,
    required this.selectedId,
    required this.onSelect,
  });

  final Zone zone;
  final List<Sector> sectors;
  final String? selectedId;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(zone.label, style: AppText.helper),
          const SizedBox(height: AppSpace.xxs),
          Wrap(
            spacing: AppSpace.xs,
            runSpacing: AppSpace.xs,
            children: [
              for (final sector in sectors)
                GdrChoicePill(
                  label: sector.shortName,
                  selected: sector.id == selectedId,
                  onTap: () => onSelect(sector.id),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
