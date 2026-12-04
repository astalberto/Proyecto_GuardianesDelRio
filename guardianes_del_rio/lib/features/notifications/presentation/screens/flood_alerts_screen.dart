import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/core_providers.dart';
import '../../../../core/domain/usecases/external_link_usecases.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_card.dart';
import '../../../../core/widgets/gdr_chip.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/safety_disclaimer.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/flood_alert.dart';
import '../viewmodels/flood_alerts_viewmodel.dart';

/// Alertas de crecida (RF-10, ADR-0031 y ADR-0032): primero qué hacer si el
/// río crece, luego los avisos en el teléfono y las alertas de los últimos 7
/// días, cada una con su origen: advertencia oficial del INAMHI o pronóstico
/// de GEOGLOWS. Es información de seguridad: la ve cualquiera, también un
/// invitado.
class FloodAlertsScreen extends ConsumerWidget {
  const FloodAlertsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alerts = ref.watch(recentFloodAlertsViewModelProvider);
    return GdrScreen(
      children: [
        const ScreenHeader(
          backLabel: 'Perfil y progreso',
          backLocation: AppRoutes.profile,
          overline: 'Seguridad',
          title: 'Alertas de crecida',
        ),
        const InfoBox(
          tone: InfoBoxTone.safety,
          title: 'Si el río crece',
          message: floodSafetySteps,
        ),
        const SafetyDisclaimer(),
        const _PushSection(),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionTitle(
              'Alertas recientes',
              count: alerts.value == null ? null : '${alerts.value!.length}',
            ),
            AsyncValueView(
              value: alerts,
              onRetry: () => ref.invalidate(recentFloodAlertsViewModelProvider),
              exitLabel: 'Volver a Perfil',
              exitLocation: AppRoutes.profile,
              data: (alerts) => alerts.isEmpty
                  ? const EmptyView(
                      title: 'Sin alertas en los últimos 7 días',
                      message:
                          'Revisamos cada 3 horas las advertencias del INAMHI '
                          'y el pronóstico del caudal de los ríos Malacatos, '
                          'Zamora y Jipiro.',
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final alert in alerts) ...[
                          _AlertCard(alert: alert),
                          const SizedBox(height: AppSpace.sm),
                        ],
                      ],
                    ),
            ),
          ],
        ),
        const InfoBox(
          title: 'De dónde salen las alertas',
          message:
              'Las marcadas «Oficial» son advertencias del INAMHI. Las '
              'marcadas «Pronóstico» salen del caudal que calcula un modelo '
              'con el pronóstico del clima, no de sensores en el río, y no son '
              'alertas oficiales. Sigue siempre las indicaciones de la '
              'Secretaría de Gestión de Riesgos y del ECU 911.',
        ),
        const GdrFootnote(
          'Advertencias oficiales del Instituto Nacional de Meteorología e '
          'Hidrología (INAMHI). Contiene información del GEOGLOWS ECMWF '
          'Streamflow Service, disponible con la licencia Creative Commons '
          'CC BY 4.0.',
        ),
      ],
    );
  }
}

/// Qué hacer si el río crece: va arriba en la pantalla y en cada alerta.
const floodSafetySteps =
    'Aléjate de la orilla, no cruces el río ni las quebradas y busca un '
    'lugar alto.';

/// Activar o desactivar los avisos. El permiso del sistema se pide solo al
/// tocar el botón, después de explicar para qué sirve (plan §2).
class _PushSection extends ConsumerWidget {
  const _PushSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(floodAlertsViewModelProvider).value;
    if (state == null) return const SizedBox.shrink();
    final viewModel = ref.read(floodAlertsViewModelProvider.notifier);
    final settings = state.settings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle('Avisos en tu teléfono'),
        if (!settings.supported)
          const InfoBox(
            message:
                'Los avisos llegan a la app instalada en el teléfono. Aquí '
                'puedes revisar las alertas recientes.',
          )
        else if (settings.enabled) ...[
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
            'Te avisaremos si el INAMHI emite una advertencia fuerte para '
            'Loja o si el pronóstico muestra una crecida, a cualquier hora: '
            'es un aviso de seguridad.',
            style: AppText.body,
          ),
          const SizedBox(height: AppSpace.md),
          GdrButton.secondary(
            label: state.busy ? 'Desactivando…' : 'Desactivar avisos',
            onPressed: state.busy
                ? null
                : () async {
                    if (await _confirmDisable(context)) {
                      await viewModel.setEnabled(false);
                    }
                  },
          ),
        ] else ...[
          Text(
            'Te pediremos permiso para enviarte notificaciones. Solo las '
            'usamos para avisarte de una crecida; no guardamos tu ubicación '
            'ni tu número.',
            style: AppText.body,
          ),
          const SizedBox(height: AppSpace.md),
          GdrButton(
            label: state.busy ? 'Activando…' : 'Activar avisos',
            icon: AppIcons.flood,
            onPressed: state.busy ? null : () => viewModel.setEnabled(true),
          ),
        ],
        if (state.notice case final notice?) ...[
          const SizedBox(height: AppSpace.md),
          InfoBox(
            tone: InfoBoxTone.warning,
            message: switch (notice) {
              FloodAlertsNotice.permissionDenied =>
                'No diste permiso para las notificaciones. Puedes darlo en '
                    'los ajustes del teléfono; mientras tanto, revisa aquí '
                    'las alertas.',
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

class _AlertCard extends ConsumerWidget {
  const _AlertCard({required this.alert});

  final FloodAlert alert;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = alert.active;
    final (levelLabel, variant) = switch (alert.level) {
      FloodLevel.warning => ('Alerta', GdrChipVariant.warning),
      FloodLevel.watch => ('Vigilancia', GdrChipVariant.info),
    };
    return GdrCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpace.xs,
            runSpacing: AppSpace.xs,
            children: [
              GdrChip(levelLabel, variant: variant, icon: AppIcons.warning),
              if (alert.isOfficial)
                GdrChip(
                  'Oficial · ${alert.issuer ?? 'INAMHI'}',
                  icon: AppIcons.checkCircle,
                )
              else
                const GdrChip('Pronóstico', variant: GdrChipVariant.locked),
              GdrChip(
                active ? 'Vigente' : 'Terminó',
                variant: active
                    ? GdrChipVariant.warning
                    : GdrChipVariant.locked,
              ),
            ],
          ),
          const SizedBox(height: AppSpace.sm),
          Text(_capitalized(alert.label), style: AppText.titleCard),
          const SizedBox(height: AppSpace.xxs),
          Text(_summary(alert), style: AppText.body),
          if (alert.sectorNames.isNotEmpty) ...[
            const SizedBox(height: AppSpace.xxs),
            Text(
              _sectors(alert),
              style: AppText.helper.copyWith(color: AppColors.textMuted),
            ),
          ],
          if (active) ...[
            const SizedBox(height: AppSpace.md),
            _WhatToDo(alert: alert),
          ],
        ],
      ),
    );
  }

  /// Qué dice la alerta: el pico pronosticado, o el plazo de la advertencia.
  static String _summary(FloodAlert alert) {
    final peakFlow = alert.peakFlow;
    final peakAt = alert.peakAt?.toLocal();
    if (!alert.isOfficial && peakFlow != null && peakAt != null) {
      return 'Pico pronosticado: ${_flow(peakFlow)} m³/s el '
          '${_when(peakAt)}.';
    }
    final until = alert.expiresAt.toLocal();
    final since = alert.startsAt?.toLocal();
    return since == null
        ? 'Advertencia vigente hasta el ${_when(until)}.'
        : 'Advertencia desde el ${_when(since)} hasta el ${_when(until)}.';
  }

  /// Una advertencia oficial suele cubrir toda la ciudad: si son más de 3
  /// sectores, se dice cuántos en vez de listarlos todos.
  static String _sectors(FloodAlert alert) {
    final names = alert.sectorNames;
    if (!alert.isOfficial) return 'Sectores cercanos: ${names.join(', ')}.';
    if (names.length > 3) {
      return 'Cubre ${names.length} sectores de Loja con riesgo de inundación.';
    }
    return 'Cubre: ${names.join(', ')}.';
  }

  static String _when(DateTime date) =>
      '${formatLongDate(date)} a las ${_time(date)}';

  static String _capitalized(String text) =>
      text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);

  /// Coma decimal, como se escribe en Ecuador: `31,2`.
  static String _flow(double value) =>
      value.toStringAsFixed(1).replaceAll('.', ',');

  static String _time(DateTime date) =>
      '${date.hour.toString().padLeft(2, '0')}:'
      '${date.minute.toString().padLeft(2, '0')}';
}

/// El siguiente paso después de una alerta vigente: qué hacer, llamar al 911
/// y ver el boletín del INAMHI (el de la advertencia, o su portada si es un
/// pronóstico).
class _WhatToDo extends ConsumerWidget {
  const _WhatToDo({required this.alert});

  final FloodAlert alert;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final instruction = alert.instruction;
    final bulletin = alert.url ?? inamhiHomeUri;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Qué hacer', style: AppText.label),
        const SizedBox(height: AppSpace.xxs),
        Text(floodSafetySteps, style: AppText.body),
        if (instruction != null) ...[
          const SizedBox(height: AppSpace.xs),
          Text('El INAMHI indica: $instruction', style: AppText.body),
        ],
        const SizedBox(height: AppSpace.sm),
        const CallEmergencyButton(),
        GdrTextLink(
          label: alert.url == null
              ? 'Ver las advertencias del INAMHI'
              : 'Ver el boletín del INAMHI',
          arrow: true,
          onPressed: () async {
            final opened = await ref.read(openExternalLinkUseCaseProvider)(
              bulletin,
            );
            if (!opened && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('No pudimos abrir la página del INAMHI.'),
                ),
              );
            }
          },
        ),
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
              'Podrás seguir viéndolas aquí.',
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
