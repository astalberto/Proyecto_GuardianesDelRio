import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/core_providers.dart';
import '../../../../core/domain/entities/player_progress.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/badge_tile.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../../core/widgets/state_views.dart';

/// Premios e insignias: el álbum completo, con cómo se gana cada una. El
/// estado lo calcula el backend; aquí solo se muestra.
class BadgesScreen extends ConsumerWidget {
  const BadgesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(playerProgressProvider);
    final savedOnServer = ref.watch(serverProgressProvider);
    return GdrScreen(
      children: [
        const ScreenHeader(
          backLabel: 'Perfil y progreso',
          backLocation: AppRoutes.profile,
          overline: 'Tu colección',
          title: 'Premios e insignias',
          description:
              'Cada insignia se gana aprendiendo y jugando. Toca Retos o '
              'Lecciones para seguir sumando.',
        ),
        AsyncValueView(
          value: progress,
          onRetry: () => ref.invalidate(playerProgressProvider),
          exitLabel: 'Volver a Perfil',
          exitLocation: AppRoutes.profile,
          data: (progress) =>
              _BadgesBody(progress, savedOnServer: savedOnServer),
        ),
      ],
    );
  }
}

class _BadgesBody extends StatelessWidget {
  const _BadgesBody(this.progress, {required this.savedOnServer});

  final PlayerProgress progress;

  /// Modo servidor: las insignias se guardan con la sesión.
  final bool savedOnServer;

  @override
  Widget build(BuildContext context) {
    final badges = progress.badges;
    final inProgress = badges
        .where((badge) => badge.state == BadgeState.inProgress)
        .length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GdrRow(
          children: [
            GdrMetric(
              value: '${progress.unlockedBadges}',
              label: progress.unlockedBadges == 1 ? 'lograda' : 'logradas',
            ),
            GdrMetric(value: '$inProgress', label: 'en progreso'),
          ],
        ),
        const SizedBox(height: AppSpace.block),
        SectionTitle(
          'Álbum',
          count: '${progress.unlockedBadges} de ${badges.length}',
        ),
        BadgeGrid(badges, showDescription: true),
        const SizedBox(height: AppSpace.block),
        GdrButton(
          label: 'Ir a los retos',
          arrow: true,
          onPressed: () => context.go(AppRoutes.play),
        ),
        const SizedBox(height: AppSpace.block),
        InfoBox(
          tone: InfoBoxTone.safety,
          title: 'Tu privacidad',
          message: savedOnServer
              ? 'Tus insignias se guardan con tu sesión y solo tú las ves.'
              : 'Tus insignias se guardan solo en este teléfono.',
        ),
      ],
    );
  }
}
