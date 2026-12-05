import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/domain/entities/sector.dart';
import '../../../../core/domain/entities/zone.dart';
import '../../../../core/core_providers.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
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
import '../../domain/repositories/report_photo_repository.dart';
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
          backLabel: 'Reportar',
          backLocation: AppRoutes.reports,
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
          exitLabel: 'Volver a Reportar',
          exitLocation: AppRoutes.reports,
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

  Future<void> _pickPhoto(PhotoSource source) async {
    final error = await _viewModel.pickPhoto(source);
    if (error == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
  }

  /// Qué falta para poder enviar, en una frase.
  static String _missing(NewReportState state) {
    final parts = [
      if (state.category == null) 'elige qué viste',
      if (state.sector == null) 'elige dónde',
      if (state.needsPhoto) 'agrega una foto',
      if (!state.safetyConfirmed) 'confirma que estás seguro',
    ];
    if (parts.isEmpty) return 'Revisa el formulario.';
    final sentence = parts.length == 1
        ? parts.single
        : '${parts.sublist(0, parts.length - 1).join(', ')} y ${parts.last}';
    return 'Para enviar, $sentence.';
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final category = state.category;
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
        GdrFieldLabel(
          'Foto',
          required:
              state.photosAvailable &&
              (category == null || reportNeedsPhoto(category)),
          help: category == ReportCategory.smell
              ? 'El mal olor no se fotografía: puedes enviarlo sin foto.'
              : null,
        ),
        _PhotoField(
          state: state,
          onPick: _pickPhoto,
          onRemove: _viewModel.removePhoto,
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
            _missing(state),
            textAlign: TextAlign.center,
            style: AppText.helper,
          ),
        ],
        const SizedBox(height: AppSpace.block),
        GdrFootnote(
          ref.watch(serverProgressProvider)
              ? 'Tu privacidad: no guardamos tu nombre, tu correo ni tu '
                    'ubicación exacta; solo el sector que elegiste. La foto '
                    'solo la ve la moderación y nunca se publica. Nadie más '
                    've quién envió el reporte.'
              : 'Tu privacidad: no guardamos tu nombre ni tu ubicación '
                    'exacta; solo el sector que elegiste. En esta versión sin '
                    'servidor el reporte y su foto se guardan en tu teléfono.',
        ),
      ],
    );
  }
}

/// La foto del reporte (ADR-0023): tomarla, elegirla, verla y cambiarla.
class _PhotoField extends StatelessWidget {
  const _PhotoField({
    required this.state,
    required this.onPick,
    required this.onRemove,
  });

  final NewReportState state;
  final ValueChanged<PhotoSource> onPick;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    if (!state.photosAvailable) {
      return const GdrUploadZone(
        icon: AppIcons.photo,
        title: 'La foto se agrega desde el teléfono',
        helper: 'En esta versión el reporte se envía sin foto.',
      );
    }
    final busy = state.pickingPhoto || state.submitting;
    final photo = state.photoPath;
    if (photo == null) {
      return GdrUploadZone(
        icon: AppIcons.camera,
        title: state.pickingPhoto
            ? 'Abriendo…'
            : 'Agrega una foto del problema',
        helper:
            'Fotografía el río o la basura, nunca a personas. Solo la ve la '
            'moderación.',
        action: Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSpace.xs,
          runSpacing: AppSpace.xs,
          children: [
            GdrButton.secondary(
              label: 'Tomar foto',
              icon: AppIcons.camera,
              onPressed: busy ? null : () => onPick(PhotoSource.camera),
            ),
            GdrButton.secondary(
              label: 'Elegir de la galería',
              icon: AppIcons.photo,
              onPressed: busy ? null : () => onPick(PhotoSource.gallery),
            ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: AppRadius.brLg,
          child: Container(
            height: 200,
            color: AppColors.tint,
            child: Image.file(
              File(photo),
              fit: BoxFit.cover,
              semanticLabel: 'Foto elegida para el reporte',
              errorBuilder: (_, _, _) => Center(
                child: Text(
                  'No se pudo mostrar la foto',
                  style: AppText.helper,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpace.xs),
        Wrap(
          spacing: AppSpace.xs,
          runSpacing: AppSpace.xs,
          children: [
            GdrButton.secondary(
              label: 'Cambiar foto',
              icon: AppIcons.camera,
              onPressed: busy ? null : () => onPick(PhotoSource.camera),
            ),
            GdrButton.secondary(
              label: 'Quitar foto',
              icon: AppIcons.close,
              onPressed: busy ? null : onRemove,
            ),
          ],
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
