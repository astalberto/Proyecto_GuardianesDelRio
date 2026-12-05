import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/domain/entities/zone.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_chip.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/gdr_form.dart';
import '../../../../core/widgets/safety_disclaimer.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../../core/widgets/state_views.dart';
import '../viewmodels/flood_alerts_viewmodel.dart';

/// Avisos de crecida en el teléfono (RF-10, ADR-0031 y ADR-0036): activarlos,
/// elegir la zona y desactivarlos. Las alertas mismas viven en Eco-Datos; esta
/// pantalla es una preferencia, así que cuelga de "Cuenta y privacidad". La
/// ve cualquiera, también un invitado: es seguridad.
class FloodNoticesScreen extends ConsumerWidget {
  const FloodNoticesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(floodAlertsViewModelProvider);
    return GdrScreen(
      children: [
        const ScreenHeader(
          backLabel: 'Cuenta y privacidad',
          backLocation: AppRoutes.accountSettings,
          overline: 'Seguridad',
          title: 'Avisos de crecida',
          description:
              'Un aviso en el teléfono si el INAMHI emite una advertencia '
              'fuerte para Loja o si el pronóstico muestra una crecida.',
        ),
        AsyncValueView(
          value: state,
          onRetry: () => ref.invalidate(floodAlertsViewModelProvider),
          exitLabel: 'Volver a Cuenta y privacidad',
          exitLocation: AppRoutes.accountSettings,
          data: (state) => _NoticesBody(state: state),
        ),
        const SafetyDisclaimer(),
      ],
    );
  }
}

class _NoticesBody extends ConsumerWidget {
  const _NoticesBody({required this.state});

  final FloodAlertsState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewModel = ref.read(floodAlertsViewModelProvider.notifier);
    final settings = state.settings;
    if (!settings.supported) {
      return const InfoBox(
        message:
            'Los avisos llegan a la app instalada en el teléfono. Las alertas '
            'de los últimos 7 días están en Eco-Datos.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (settings.enabled) ...[
          const Align(
            alignment: Alignment.centerLeft,
            child: GdrChip(
              'Avisos activados',
              variant: GdrChipVariant.success,
              icon: AppIcons.checkCircle,
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          Text(
            'Llegan a cualquier hora: son avisos de seguridad.',
            style: AppText.body,
          ),
        ] else
          Text(
            'Te pediremos permiso para enviarte notificaciones. Solo las '
            'usamos para avisarte de una crecida; no guardamos tu ubicación '
            'ni tu número.',
            style: AppText.body,
          ),
        const SizedBox(height: AppSpace.xl),
        const SectionTitle('Zona'),
        Text(
          'Elige de dónde quieres los avisos. Una advertencia para toda la '
          'ciudad llega a todas las zonas.',
          style: AppText.helper,
        ),
        const SizedBox(height: AppSpace.sm),
        Wrap(
          spacing: AppSpace.xs,
          runSpacing: AppSpace.xs,
          children: [
            for (final zone in <Zone?>[null, ...Zone.values])
              GdrChoicePill(
                label: zone?.label ?? 'Toda Loja',
                selected: settings.zone == zone,
                onTap: () => viewModel.setZone(zone),
              ),
          ],
        ),
        const SizedBox(height: AppSpace.xl),
        if (settings.enabled)
          GdrButton.secondary(
            label: state.busy ? 'Guardando…' : 'Desactivar avisos',
            onPressed: state.busy
                ? null
                : () async {
                    if (await _confirmDisable(context)) {
                      await viewModel.setEnabled(false);
                    }
                  },
          )
        else
          GdrButton(
            label: state.busy ? 'Activando…' : 'Activar avisos',
            icon: AppIcons.flood,
            onPressed: state.busy ? null : () => viewModel.setEnabled(true),
          ),
        if (state.notice case final notice?) ...[
          const SizedBox(height: AppSpace.md),
          InfoBox(
            tone: InfoBoxTone.warning,
            message: switch (notice) {
              FloodAlertsNotice.permissionDenied =>
                'No diste permiso para las notificaciones. Puedes darlo en '
                    'los ajustes del teléfono; mientras tanto, revisa las '
                    'alertas en Eco-Datos.',
              FloodAlertsNotice.failed =>
                'No pudimos cambiar los avisos. Revisa tu conexión e '
                    'inténtalo de nuevo.',
            },
          ),
        ],
      ],
    );
  }
}

/// Desactivar los avisos de seguridad pide confirmación: la acción arriba y
/// "quedarse" abajo, como en "Eliminar mi cuenta".
Future<bool> _confirmDisable(BuildContext context) async {
  final confirmed = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.xxxl,
          0,
          AppSpace.xxxl,
          AppSpace.xxxl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('¿Desactivar los avisos?', style: AppText.titleCard),
            const SizedBox(height: AppSpace.xs),
            Text(
              'Dejarás de recibir en el teléfono las alertas de crecida. '
              'Podrás seguir viéndolas en Eco-Datos.',
              style: AppText.bodyLead,
            ),
            const SizedBox(height: AppSpace.xxl),
            GdrButton(
              label: 'Desactivar avisos',
              onPressed: () => Navigator.of(sheetContext).pop(true),
            ),
            const SizedBox(height: AppSpace.sm),
            GdrButton.secondary(
              label: 'Mantener activados',
              onPressed: () => Navigator.of(sheetContext).pop(false),
            ),
          ],
        ),
      ),
    ),
  );
  return confirmed ?? false;
}
