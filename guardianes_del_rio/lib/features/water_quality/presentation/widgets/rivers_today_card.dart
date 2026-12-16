import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/domain/entities/flood_alert.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_card.dart';
import '../../../../core/widgets/gdr_nav_list.dart';
import '../../../../core/widgets/section_title.dart';
import '../../domain/entities/river_today.dart';
import '../viewmodels/rivers_today_viewmodel.dart';
import 'danger_scale.dart';

// "Los ríos hoy" es de esta feature; Inicio lo recibe del router, así
// ninguna feature importa a otra (regla 4, como "Mis reportes").

/// Inicio: cada río con su caudal estimado de ahora y qué tan peligroso está,
/// en una fila que abre Eco-Datos en ese río (ADR-0041, enmienda E-11). Lo
/// lee de un vistazo quien solo quiere saber cómo está el río.
class RiversTodayCard extends ConsumerWidget {
  const RiversTodayCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(riversTodayViewModelProvider);
    final rivers = today.value;
    if (rivers != null && rivers.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle('Los ríos hoy', count: 'Estimado'),
        if (rivers != null)
          GdrNavList(items: [for (final river in rivers) _item(context, river)])
        else if (today.hasError)
          _Unavailable(
            onRetry: () => ref.invalidate(riversTodayViewModelProvider),
          )
        else
          const _Calculating(),
        const SizedBox(height: AppSpace.xs),
        Text(
          'Lo calcula un modelo con el pronóstico del clima; no es una '
          'medición. Toca un río para ver los próximos 3 días.',
          style: AppText.helper,
        ),
      ],
    );
  }

  static GdrNavItem _item(BuildContext context, RiverToday today) {
    final river = today.river;
    final overview = today.overview;
    final level = overview?.level;
    final flow = overview == null
        ? null
        : formatFlow(overview.lead.current.flow);
    final danger = overview == null
        ? 'Sin caudal por ahora'
        : dangerTitle(level);
    return GdrNavItem(
      label: river.name,
      icon: level == null ? AppIcons.waves : AppIcons.warning,
      iconBackground: switch (level) {
        null => AppColors.tint,
        FloodLevel.watch => AppColors.warningBackground,
        FloodLevel.warning => AppColors.errorSoftBackground,
      },
      iconColor: level == null ? AppColors.navy : dangerColor(level),
      // El caudal y el peligro en una línea; el peligro siempre en palabras
      // (§12), con el tono de la escala de Eco-Datos.
      detail: Text.rich(
        TextSpan(
          children: [
            if (flow != null) ...[
              TextSpan(
                text: '$flow m³/s',
                style: AppText.label.copyWith(color: AppColors.navy),
              ),
              const TextSpan(text: '  ·  '),
            ],
            TextSpan(
              text: danger,
              style: AppText.label.copyWith(
                color: overview == null
                    ? AppColors.textMuted
                    : dangerColor(level),
              ),
            ),
          ],
        ),
      ),
      semanticLabel: [
        river.name,
        if (flow != null)
          'Caudal estimado ahora: $flow metros cúbicos por segundo',
        danger,
      ].join('. '),
      onTap: () => context.go(AppRoutes.waterQualityFor(river.id)),
    );
  }
}

/// Mientras llega el pronóstico: dice qué pasa en vez de dejar un hueco.
class _Calculating extends StatelessWidget {
  const _Calculating();

  @override
  Widget build(BuildContext context) => GdrCard.compact(
    child: Text(
      'Calculando el caudal de los ríos…',
      style: AppText.body.copyWith(color: AppColors.textMuted),
    ),
  );
}

/// Sin pronóstico (sin conexión): lo dice y deja reintentar, sin trabar el
/// resto de Inicio.
class _Unavailable extends StatelessWidget {
  const _Unavailable({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => GdrCard.compact(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('No pudimos calcular el caudal ahora', style: AppText.label),
        const SizedBox(height: AppSpace.xxs),
        Text(
          'Revisa el wifi o los datos y vuelve a intentarlo.',
          style: AppText.body,
        ),
        GdrTextLink(label: 'Intentar otra vez', onPressed: onRetry),
      ],
    ),
  );
}
