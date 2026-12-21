import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/core_providers.dart';
import '../../../../core/domain/entities/player_progress.dart';
import '../../../../core/domain/events/progress_event.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/flood_alert_widgets.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_card.dart';
import '../../../../core/widgets/gdr_chip.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/gdr_progress_bar.dart';
import '../../../../core/widgets/player_hero_card.dart';
import '../../../../core/widgets/state_views.dart';
import '../../home_providers.dart';

/// Inicio (patrón Dashboard, estándar §9), en el orden de ADR-0037, ADR-0041
/// y ADR-0042: la alerta vigente (si hay), el saludo con el nivel, cómo están
/// los ríos hoy (el "dato en vivo" del patrón), la misión del día, el estado
/// de los reportes y "Sigue aprendiendo", cada sección con su título (E-14).
/// Lo que ya está en la barra (el mapa,
/// Retos, Reportar) o en otra tarjeta de Inicio no se repite (E-12).
class HomeScreen extends ConsumerWidget {
  const HomeScreen({
    super.key,
    this.reportsSummary,
    this.riversToday,
    this.keepLearning,
  });

  /// "Mis reportes": es de la feature reports y lo pone el router, así esta
  /// feature no importa a otra (regla 4).
  final Widget? reportsSummary;

  /// "Los ríos hoy": es de water_quality y también lo pone el router. Lleva a
  /// Eco-Datos.
  final Widget? riversToday;

  /// "Sigue aprendiendo": es de learning y también lo pone el router (E-14).
  /// Dice cuántas lecciones terminó la persona y lleva a Lecciones.
  final Widget? keepLearning;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Registra el ingreso del día al abrir Inicio.
    ref.watch(homeViewModelProvider);
    final progress = ref.watch(playerProgressProvider);
    final loaded = progress.value;

    if (loaded == null) {
      return GdrScreen(
        children: [
          if (progress.error case final error?)
            ErrorView(
              error: error,
              onRetry: () => ref.invalidate(playerProgressProvider),
            )
          else
            const LoadingView(),
        ],
      );
    }

    final user = ref.watch(currentUserProvider);
    final daily = loaded.dailyMission;
    return GdrScreen(
      children: [
        const ActiveFloodAlertBanner(),
        PlayerHeroCard.compact(
          user: user,
          progress: loaded,
          title: '¡Hola, ${user.alias}!',
          onTap: () => context.go(AppRoutes.levels),
        ),
        ?riversToday,
        if (daily != null) _DailyMissionCard(daily),
        ?reportsSummary,
        ?keepLearning,
      ],
    );
  }
}

/// La misión del día: lo que cuenta, cuánto falta y el acceso a todas las
/// misiones, que viven en Retos.
class _DailyMissionCard extends StatelessWidget {
  const _DailyMissionCard(this.mission);

  final MissionStatus mission;

  @override
  Widget build(BuildContext context) {
    final remaining = mission.endsAt.difference(DateTime.now());
    final label = _progressLabel(mission);
    return GdrCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Chip a la izquierda y plazo a la derecha (§8.4); con el texto
          // grande, el plazo baja a su propia línea en vez de partir el chip.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpace.xs,
            runSpacing: AppSpace.xs,
            children: [
              GdrChip(
                'Misión del día · ${formatReward(mission.rewardPoints)}',
                variant: GdrChipVariant.reward,
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    AppIcons.clock,
                    size: 14,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: AppSpace.xxs),
                  Text(
                    formatRemaining(remaining),
                    semanticsLabel: 'Termina en ${formatRemaining(remaining)}',
                    style: AppText.helper,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          Text(mission.title, style: AppText.titleCard),
          const SizedBox(height: AppSpace.sm),
          if (mission.completed)
            const GdrChip(
              '¡Misión cumplida! Vuelve mañana',
              variant: GdrChipVariant.success,
              icon: AppIcons.checkCircle,
            )
          else ...[
            Text(label, style: AppText.label.copyWith(color: AppColors.teal)),
            const SizedBox(height: 6),
            GdrProgressBar(
              value: mission.current / mission.target,
              semanticLabel: label,
            ),
          ],
          const SizedBox(height: AppSpace.md),
          GdrButton.secondary(
            label: 'Ver misiones',
            onPressed: () => context.go(AppRoutes.missions),
          ),
        ],
      ),
    );
  }

  static String _progressLabel(MissionStatus mission) {
    final noun = mission.eventType == ProgressEventType.questionAnswered
        ? 'preguntas'
        : 'completadas';
    return '${mission.current} / ${mission.target} $noun';
  }
}
