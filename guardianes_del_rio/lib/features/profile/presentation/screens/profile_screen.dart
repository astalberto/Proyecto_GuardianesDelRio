import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/core_providers.dart';
import '../../../../core/domain/entities/app_user.dart';
import '../../../../core/domain/entities/player_progress.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_card.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/player_hero_card.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../../core/widgets/state_views.dart';

/// Perfil y progreso (patrón Colección / Perfil, estándar §9). Solo lectura.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(playerProgressProvider);
    final user = ref.watch(currentUserProvider);
    return GdrScreen(
      children: [
        const ScreenHeader(overline: 'Tu espacio', title: 'Perfil y progreso'),
        AsyncValueView(
          value: progress,
          onRetry: () => ref.invalidate(playerProgressProvider),
          exitLabel: 'Volver a Inicio',
          exitLocation: AppRoutes.home,
          data: (progress) => _ProfileBody(user: user, progress: progress),
        ),
      ],
    );
  }
}

class _ProfileBody extends StatelessWidget {
  const _ProfileBody({required this.user, required this.progress});

  final AppUser user;
  final PlayerProgress progress;

  @override
  Widget build(BuildContext context) {
    final badges = progress.badges;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PlayerHeroCard(
          user: user,
          progress: progress,
          title: user.alias,
          subtitle: 'Perfil de invitado',
        ),
        const SizedBox(height: AppSpace.block),
        GdrRow(
          children: [
            GdrMetric(
              value: '${progress.quizzesCompleted}',
              label: 'trivias hechas',
            ),
            GdrMetric(
              value: '${progress.lessonsCompleted}',
              label: 'lecciones',
            ),
            GdrMetric(
              value: '${progress.missionsCompleted}',
              label: 'misiones',
            ),
          ],
        ),
        const SizedBox(height: AppSpace.block),
        SectionTitle(
          'Álbum de insignias',
          count: '${progress.unlockedBadges} de ${badges.length}',
        ),
        for (var i = 0; i < badges.length; i += 2)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.sm),
            child: GdrRow(
              children: [
                _BadgeTile(badges[i]),
                if (i + 1 < badges.length)
                  _BadgeTile(badges[i + 1])
                else
                  const SizedBox.shrink(),
              ],
            ),
          ),
        const SizedBox(height: AppSpace.sm),
        GdrButton.secondary(
          label: 'Ver misiones',
          arrow: true,
          onPressed: () => context.go(AppRoutes.missions),
        ),
        const SizedBox(height: AppSpace.block),
        const InfoBox(
          tone: InfoBoxTone.safety,
          title: 'Tu privacidad',
          message:
              'Tu avance se guarda solo en este teléfono. No pedimos tu '
              'nombre, tu foto ni tu ubicación.',
        ),
      ],
    );
  }
}

class _BadgeTile extends StatelessWidget {
  const _BadgeTile(this.badge);

  final BadgeStatus badge;

  @override
  Widget build(BuildContext context) {
    final (background, foreground, status) = switch (badge.state) {
      BadgeState.unlocked => (AppColors.lime, AppColors.navy, '¡Lograda!'),
      BadgeState.inProgress => (
        AppColors.tint,
        AppColors.navy,
        '${badge.current} / ${badge.target} · En progreso',
      ),
      BadgeState.locked => (
        AppColors.lockedBackground,
        AppColors.locked,
        'Bloqueada',
      ),
      BadgeState.comingSoon => (
        AppColors.lockedBackground,
        AppColors.locked,
        'Próximamente',
      ),
    };
    return MergeSemantics(
      child: GdrCard.compact(
        child: Column(
          children: [
            GdrIconBadge(
              icon: badge.isUnlocked || badge.state == BadgeState.inProgress
                  ? AppIcons.byName(badge.iconName)
                  : AppIcons.lock,
              size: 48,
              background: background,
              foreground: foreground,
            ),
            const SizedBox(height: AppSpace.xs),
            Text(
              badge.name,
              textAlign: TextAlign.center,
              style: AppText.label.copyWith(fontSize: 13),
            ),
            const SizedBox(height: 2),
            Text(status, textAlign: TextAlign.center, style: AppText.helper),
          ],
        ),
      ),
    );
  }
}
