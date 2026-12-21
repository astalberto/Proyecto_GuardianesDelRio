import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core_providers.dart';
import '../domain/entities/flood_alert.dart';
import '../domain/usecases/external_link_usecases.dart';
import '../navigation/app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../utils/formatters.dart';
import 'gdr_button.dart';
import 'gdr_card.dart';
import 'gdr_chip.dart';
import 'gdr_common.dart';
import 'gdr_pressable.dart';
import 'safety_disclaimer.dart';
import 'section_title.dart';
import 'state_views.dart';

// Alertas de crecida (RF-10, ADR-0031 y ADR-0032). Viven en `core/` porque
// las muestran Eco-Datos (el estado del río), Inicio (la vigente) y el mapa,
// que son de features distintas (regla 4).

/// Qué hacer si el río crece. La pantalla lo dice una sola vez, en
/// [FloodSafetyBox] (E-12).
const floodSafetySteps =
    'Aléjate de la orilla, no cruces el río ni las quebradas y busca un '
    'lugar alto.';

/// El nombre del nivel, como en los chips y en el push: «Vigilancia» o
/// «Alerta».
String floodLevelName(FloodLevel level) => switch (level) {
  FloodLevel.watch => 'Vigilancia',
  FloodLevel.warning => 'Alerta',
};

/// Qué tan peligroso es el nivel, dicho en palabras para que nadie tenga que
/// saber qué es la vigilancia (ADR-0040). El push del backend usa las mismas.
String floodDanger(FloodLevel level) => switch (level) {
  FloodLevel.watch => 'peligro moderado',
  FloodLevel.warning => 'peligro alto',
};

/// Qué hacer si el río crece, el límite de lo que dice la app y el 911, en un
/// solo recuadro (E-12). Antes se repetía en cada alerta, debajo de ellas y al
/// final de Eco-Datos: cuatro veces lo mismo se termina saltando.
class FloodSafetyBox extends StatelessWidget {
  const FloodSafetyBox({super.key});

  static const title = 'Qué hacer si el río crece';

  static const message =
      '$floodSafetySteps Esta app no garantiza que el agua sea segura: ante '
      'una emergencia, llama al ECU 911.';

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      InfoBox(tone: InfoBoxTone.safety, title: title, message: message),
      SizedBox(height: AppSpace.sm),
      CallEmergencyButton(),
    ],
  );
}

/// Bloque "Alertas" de Eco-Datos: las de los últimos 7 días, qué hacer y de
/// dónde salen. Es información de seguridad: la ve cualquiera, también un
/// invitado.
class FloodAlertsBlock extends ConsumerWidget {
  const FloodAlertsBlock({
    super.key,
    this.onManageNotices,
    this.riverId,
    this.inTab = false,
  });

  /// Abre los avisos en el teléfono; `null` si no hay dónde ir.
  final VoidCallback? onManageNotices;

  /// Solo las de este río y las que no nombran ninguno, como las del INAMHI.
  /// `null`: todas.
  final String? riverId;

  /// En la pestaña "Alertas" de un río (E-13): sin título, porque lo dice la
  /// pestaña, y sin [FloodSafetyBox], que la pantalla muestra debajo de las
  /// pestañas para que se vea en todas.
  final bool inTab;

  bool _concerns(FloodAlert alert) =>
      riverId == null || alert.riverId == null || alert.riverId == riverId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alerts = ref.watch(recentFloodAlertsProvider);
    final value = alerts.value?.where(_concerns).toList();
    final active = value?.where((alert) => alert.active).length ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!inTab)
          SectionTitle(
            'Alertas',
            count: value == null
                ? null
                : active > 0
                ? active == 1
                      ? '1 vigente'
                      : '$active vigentes'
                : '${value.length}',
          ),
        AsyncValueView(
          value: alerts,
          onRetry: () => ref.invalidate(recentFloodAlertsProvider),
          data: (all) => switch (all.where(_concerns).toList()) {
            [] => const InfoBox(
              title: 'Sin alertas en los últimos 7 días',
              message:
                  'Aquí aparecen las advertencias del INAMHI y las crecidas '
                  'que marca el pronóstico.',
            ),
            final alerts => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, alert) in alerts.indexed) ...[
                  if (index > 0) const SizedBox(height: AppSpace.sm),
                  FloodAlertCard(alert: alert),
                ],
              ],
            ),
          },
        ),
        if (!inTab) ...[
          const SizedBox(height: AppSpace.md),
          const FloodSafetyBox(),
        ],
        if (onManageNotices case final manage?) ...[
          const SizedBox(height: AppSpace.sm),
          GdrTextLink(
            label: 'Recibir los avisos en tu teléfono',
            arrow: true,
            onPressed: manage,
          ),
        ],
        // De dónde sale cada alerta, plegado (ADR-0041): quien solo quiere
        // saber si hay peligro no tiene que leer las fuentes primero.
        const MoreInfo(
          title: '¿De dónde salen las alertas?',
          child: GdrFootnote(
            'Las alertas «Oficial» son advertencias del Instituto Nacional de '
            'Meteorología e Hidrología (INAMHI). Las «Pronóstico» salen del '
            'caudal que calcula un modelo con el pronóstico del clima, no de '
            'sensores, y no son alertas oficiales: contiene información del '
            'GEOGLOWS ECMWF Streamflow Service (CC BY 4.0). Sigue siempre las '
            'indicaciones de la Secretaría de Gestión de Riesgos y del ECU '
            '911.',
          ),
        ),
      ],
    );
  }
}

/// Aviso arriba de Inicio y del mapa, solo mientras hay una alerta vigente.
/// Abre Eco-Datos, donde está "Qué hacer". Sin alertas no ocupa lugar.
class ActiveFloodAlertBanner extends ConsumerWidget {
  const ActiveFloodAlertBanner({super.key, this.padding = EdgeInsets.zero});

  /// Aire alrededor, solo cuando se muestra.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alerts = ref.watch(recentFloodAlertsProvider).value ?? const [];
    final active = [
      for (final alert in alerts)
        if (alert.active) alert,
    ];
    if (active.isEmpty) return const SizedBox.shrink();
    final strongest = active.firstWhere(
      (alert) => alert.level == FloodLevel.warning,
      orElse: () => active.first,
    );
    // "Alerta de crecida: peligro alto", y debajo el río.
    final headline =
        '${floodLevelName(strongest.level)} de crecida: '
        '${floodDanger(strongest.level)}';
    final more = active.length > 1 ? ' y ${active.length - 1} más' : '';
    final banner = Semantics(
      liveRegion: true,
      container: true,
      child: GdrPressable(
        onTap: () => context.go(AppRoutes.waterQuality),
        semanticLabel:
            '$headline. ${capitalized(strongest.label)}$more. Ver qué hacer',
        borderRadius: AppRadius.brLg,
        decoration: const BoxDecoration(
          color: AppColors.warningBackground,
          borderRadius: AppRadius.brLg,
          border: Border.fromBorderSide(BorderSide(color: AppColors.warning)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.lg),
          child: ExcludeSemantics(
            child: Row(
              children: [
                const Icon(AppIcons.flood, size: 24, color: AppColors.navy),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(headline, style: AppText.label),
                      const SizedBox(height: 2),
                      Text(
                        '${capitalized(strongest.label)}$more',
                        style: AppText.body,
                      ),
                      const SizedBox(height: AppSpace.xxs),
                      Text(
                        'Ver qué hacer →',
                        style: AppText.label.copyWith(color: AppColors.teal),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return Padding(padding: padding, child: banner);
  }
}

/// Una alerta con su nivel, su origen («Oficial» o «Pronóstico») y si sigue
/// vigente, todo en texto (estándar §12). La vigente pliega en "Ver detalle"
/// lo que indica el INAMHI y su boletín; qué hacer lo dice [FloodSafetyBox].
class FloodAlertCard extends ConsumerWidget {
  const FloodAlertCard({super.key, required this.alert});

  final FloodAlert alert;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = alert.active;
    final levelLabel = floodLevelName(alert.level);
    final variant = alert.level == FloodLevel.warning
        ? GdrChipVariant.warning
        : GdrChipVariant.info;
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
          Text(capitalized(alert.label), style: AppText.titleCard),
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
            const SizedBox(height: AppSpace.xs),
            _AlertDetail(alert: alert),
          ],
        ],
      ),
    );
  }

  /// Qué dice la alerta: primero qué tan peligrosa es, y después el pico
  /// pronosticado o el plazo de la advertencia.
  static String _summary(FloodAlert alert) {
    final danger = capitalized(floodDanger(alert.level));
    final peakFlow = alert.peakFlow;
    final peakAt = alert.peakAt?.toLocal();
    if (!alert.isOfficial && peakFlow != null && peakAt != null) {
      return '$danger: el pronóstico llega a ${formatFlow(peakFlow)} m³/s el '
          '${_when(peakAt)}.';
    }
    final until = alert.expiresAt.toLocal();
    final since = alert.startsAt?.toLocal();
    return since == null
        ? '$danger. Advertencia vigente hasta el ${_when(until)}.'
        : '$danger. Advertencia desde el ${_when(since)} hasta el '
              '${_when(until)}.';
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
      '${formatLongDate(date)} a las ${formatHour(date)}';
}

/// El detalle de una alerta vigente, plegado (E-12): lo que indica el INAMHI,
/// que suele ser largo, y su boletín (el de la advertencia, o su portada si es
/// un pronóstico).
class _AlertDetail extends StatelessWidget {
  const _AlertDetail({required this.alert});

  final FloodAlert alert;

  @override
  Widget build(BuildContext context) {
    final instruction = alert.instruction;
    final bulletin = alert.url ?? inamhiHomeUri;
    return MoreInfo(
      title: 'Ver detalle',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (instruction != null)
            Text('El INAMHI indica: $instruction', style: AppText.body),
          _BulletinLink(alert: alert, bulletin: bulletin),
        ],
      ),
    );
  }
}

class _BulletinLink extends ConsumerWidget {
  const _BulletinLink({required this.alert, required this.bulletin});

  final FloodAlert alert;
  final Uri bulletin;

  @override
  Widget build(BuildContext context, WidgetRef ref) => GdrTextLink(
    label: alert.url == null
        ? 'Ver las advertencias del INAMHI'
        : 'Ver el boletín del INAMHI',
    arrow: true,
    onPressed: () async {
      final opened = await ref.read(openExternalLinkUseCaseProvider)(bulletin);
      if (!opened && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No pudimos abrir la página del INAMHI.'),
          ),
        );
      }
    },
  );
}
