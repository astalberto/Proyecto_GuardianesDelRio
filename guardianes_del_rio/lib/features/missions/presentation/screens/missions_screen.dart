import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/navigation/app_routes.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/mission.dart';
import '../viewmodels/missions_viewmodel.dart';
import '../widgets/mission_card.dart';

/// Misiones ambientales, dentro de Inicio.
class MissionsScreen extends ConsumerWidget {
  const MissionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final missions = ref.watch(missionsViewModelProvider);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            const ScreenHeader(
              backLabel: 'Inicio',
              backLocation: AppRoutes.home,
              overline: 'Misiones',
              title: 'Misiones ambientales',
              description:
                  'Retos para conocer y cuidar los ríos. Cada misión cumplida '
                  'te da Gotas XP.',
            ),
            const SizedBox(height: 20),
            AsyncValueView(
              value: missions,
              onRetry: () => ref.invalidate(missionsViewModelProvider),
              exitLabel: 'Volver a Inicio',
              exitLocation: AppRoutes.home,
              data: (missions) => missions.isEmpty
                  ? const EmptyView(
                      title: 'No hay misiones por ahora',
                      message: 'Vuelve pronto para descubrir nuevos retos.',
                      actionLabel: 'Volver a Inicio',
                      actionLocation: AppRoutes.home,
                    )
                  : _MissionList(missions),
            ),
          ],
        ),
      ),
    );
  }
}

class _MissionList extends StatelessWidget {
  const _MissionList(this.missions);

  final List<Mission> missions;

  @override
  Widget build(BuildContext context) {
    final count = missions.length;
    return Column(
      children: [
        SectionTitle(
          'Tus misiones',
          count: count == 1 ? '1 activa' : '$count activas',
        ),
        for (final mission in missions)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: MissionCard(
              mission: mission,
              onTap: switch (missionDestination(mission)) {
                final location? => () => context.go(location),
                null => null,
              },
            ),
          ),
      ],
    );
  }
}
