import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/domain/entities/player_progress.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/gdr_nav_list.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../../core/widgets/state_views.dart';
import '../viewmodels/missions_viewmodel.dart';
import '../widgets/mission_card.dart';

/// Misiones ambientales, dentro de Retos (ADR-0037): la parte con objetivo
/// de las Gotas XP. Inicio tiene la misión del día como atajo. El avance se
/// actualiza solo al jugar, porque lo publica el backend.
class MissionsScreen extends ConsumerWidget {
  const MissionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final missions = ref.watch(missionsViewModelProvider);
    return GdrScreen(
      children: [
        const ScreenHeader(
          backLabel: 'Retos',
          backLocation: AppRoutes.play,
          overline: 'Misiones',
          title: 'Misiones ambientales',
          description:
              'Objetivos para conocer y cuidar los ríos. Cada misión cumplida '
              'te da Gotas XP.',
        ),
        AsyncValueView(
          value: missions,
          onRetry: () => ref.invalidate(missionsViewModelProvider),
          exitLabel: 'Volver a Retos',
          exitLocation: AppRoutes.play,
          data: (missions) => missions.isEmpty
              ? const EmptyView(
                  title: 'No hay misiones por ahora',
                  message: 'Vuelve pronto para descubrir misiones nuevas.',
                  actionLabel: 'Volver a Retos',
                  actionLocation: AppRoutes.play,
                )
              : _MissionList(missions),
        ),
        const InfoBox(
          tone: InfoBoxTone.safety,
          title: 'Misiones seguras',
          message:
              'Todas las misiones se cumplen desde la app. Si alguna vez una '
              'te lleva al río, míralo desde un lugar seguro, sin acercarte '
              'al agua.',
        ),
      ],
    );
  }
}

/// Primero lo que vence pronto (la del día y la semanal), como tarjetas con su
/// barra. Después las especiales, que son muchas y sin plazo, en una lista
/// compacta: lo que falta arriba y lo cumplido al final (ADR-0041).
class _MissionList extends StatelessWidget {
  const _MissionList(this.missions);

  final List<MissionStatus> missions;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final current = [
      for (final mission in missions)
        if (mission.cadence != MissionCadence.special) mission,
    ];
    final special = [
      for (final mission in missions)
        if (mission.cadence == MissionCadence.special && !mission.completed)
          mission,
      for (final mission in missions)
        if (mission.cadence == MissionCadence.special && mission.completed)
          mission,
    ];
    final open = current.where((mission) => !mission.completed).length;
    final achieved = special.where((mission) => mission.completed).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (current.isNotEmpty) ...[
          SectionTitle(
            'Para hoy y esta semana',
            count: switch (open) {
              0 => 'Todas cumplidas',
              1 => '1 por cumplir',
              _ => '$open por cumplir',
            },
          ),
          for (final (index, mission) in current.indexed) ...[
            if (index > 0) const SizedBox(height: AppSpace.md),
            MissionCard(
              mission: mission,
              now: now,
              onTap: _destination(context, mission),
            ),
          ],
        ],
        if (special.isNotEmpty) ...[
          if (current.isNotEmpty) const SizedBox(height: AppSpace.block),
          SectionTitle(
            'Especiales',
            count: '$achieved de ${special.length} cumplidas',
          ),
          GdrNavList(
            items: [
              for (final mission in special)
                missionNavItem(mission, onTap: _destination(context, mission)),
            ],
          ),
        ],
      ],
    );
  }

  static VoidCallback? _destination(
    BuildContext context,
    MissionStatus mission,
  ) => switch (missionDestination(mission)) {
    final location? => () => context.go(location),
    null => null,
  };
}
