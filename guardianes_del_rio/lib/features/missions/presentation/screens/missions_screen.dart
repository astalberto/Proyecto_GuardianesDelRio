import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/domain/entities/player_progress.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../../core/widgets/state_views.dart';
import '../viewmodels/missions_viewmodel.dart';
import '../widgets/mission_card.dart';

/// Misiones ambientales, dentro de Retos (ADR-0036): la parte con objetivo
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

class _MissionList extends StatelessWidget {
  const _MissionList(this.missions);

  final List<MissionStatus> missions;

  @override
  Widget build(BuildContext context) {
    final active = missions.where((mission) => !mission.completed).length;
    final now = DateTime.now();
    return Column(
      children: [
        SectionTitle(
          'Tus misiones',
          count: active == 1 ? '1 por cumplir' : '$active por cumplir',
        ),
        for (final (index, mission) in missions.indexed) ...[
          if (index > 0) const SizedBox(height: AppSpace.md),
          MissionCard(
            mission: mission,
            now: now,
            onTap: switch (missionDestination(mission)) {
              final location? => () => context.go(location),
              null => null,
            },
          ),
        ],
      ],
    );
  }
}
