import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/core_providers.dart';
import '../../../../core/domain/entities/app_user.dart';
import '../../../../core/domain/entities/player_progress.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/badge_tile.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/player_hero_card.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../../core/widgets/state_views.dart';
import '../viewmodels/sign_out_viewmodel.dart';

/// Perfil y progreso (patrón Colección / Perfil, estándar §9). Muestra el
/// avance y permite cerrar la sesión.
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
          subtitle: user.isGuest ? 'Perfil de invitado' : 'Cuenta escolar',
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
        BadgeGrid(badges),
        const SizedBox(height: AppSpace.sm),
        GdrButton.secondary(
          label: 'Ver todas las insignias',
          arrow: true,
          onPressed: () => context.go(AppRoutes.badges),
        ),
        const SizedBox(height: AppSpace.md),
        GdrButton.secondary(
          label: 'Ver el ranking',
          icon: AppIcons.ranking,
          arrow: true,
          onPressed: () => context.go(AppRoutes.ranking),
        ),
        const SizedBox(height: AppSpace.md),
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
        const SizedBox(height: AppSpace.block),
        const _SignOutButton(),
      ],
    );
  }
}

/// Cerrar sesión, con una confirmación que dice qué pasa con el avance.
class _SignOutButton extends ConsumerWidget {
  const _SignOutButton();

  Future<void> _confirm(BuildContext context, WidgetRef ref) async {
    final viewModel = ref.read(signOutViewModelProvider.notifier);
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
              Text('¿Cerrar sesión?', style: AppText.titleCard),
              const SizedBox(height: AppSpace.xs),
              Text(
                viewModel.isGuest
                    ? 'Entraste como invitado: si sales, este avance no se '
                          'puede recuperar. En este teléfono podrás empezar '
                          'otra vez.'
                    : 'Podrás volver a entrar con tu cuenta escolar cuando '
                          'quieras.',
                style: AppText.bodyLead,
              ),
              const SizedBox(height: AppSpace.xxl),
              GdrButton(
                label: 'Cerrar sesión',
                onPressed: () => Navigator.of(sheetContext).pop(true),
              ),
              const SizedBox(height: AppSpace.sm),
              GdrButton.secondary(
                label: 'Quedarme',
                onPressed: () => Navigator.of(sheetContext).pop(false),
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed != true) return;
    final signedOut = await viewModel.signOut();
    if (!signedOut && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No pudimos cerrar la sesión. Inténtalo otra vez.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final leaving = ref.watch(signOutViewModelProvider).isLoading;
    return GdrButton.secondary(
      label: leaving ? 'Saliendo…' : 'Cerrar sesión',
      onPressed: leaving ? null : () => _confirm(context, ref),
    );
  }
}
