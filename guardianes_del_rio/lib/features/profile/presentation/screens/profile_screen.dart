import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/core_providers.dart';
import '../../../../core/domain/entities/app_user.dart';
import '../../../../core/domain/entities/player_progress.dart';
import '../../../../core/domain/usecases/account_usecases.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/badge_tile.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/gdr_nav_list.dart';
import '../../../../core/widgets/player_hero_card.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../../core/widgets/state_views.dart';

/// Perfil y progreso (patrón Colección / Perfil, estándar §9): el avance, las
/// insignias y "Mis reportes". La cuenta, los avisos y la privacidad están en
/// "Cuenta y privacidad" (ADR-0037). Un invitado ve cómo crear su cuenta.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key, this.reportsSection});

  /// "Mis reportes": es de la feature reports y lo pone el router, así esta
  /// feature no importa a otra (regla 4).
  final Widget? reportsSection;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(playerProgressProvider);
    final user = ref.watch(currentUserProvider);
    final access = ref.watch(accountAccessProvider(false));
    return GdrScreen(
      children: [
        const ScreenHeader(overline: 'Tu espacio', title: 'Perfil y progreso'),
        AsyncValueView(
          value: progress,
          onRetry: () => ref.invalidate(playerProgressProvider),
          exitLabel: 'Volver a Inicio',
          exitLocation: AppRoutes.home,
          data: (progress) => access == AccountAccess.guest
              ? _GuestBody(user: user, progress: progress)
              : _ProfileBody(
                  user: user,
                  progress: progress,
                  reportsSection: reportsSection,
                ),
        ),
      ],
    );
  }
}

/// Invitado en el modo servidor: no suma nada, así que en vez del álbum ve
/// cómo crear su cuenta.
class _GuestBody extends StatelessWidget {
  const _GuestBody({required this.user, required this.progress});

  final AppUser user;
  final PlayerProgress progress;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PlayerHeroCard(
          user: user,
          progress: progress,
          title: user.alias,
          subtitle: 'Exploras sin cuenta',
          onTap: () => context.go(AppRoutes.levels),
        ),
        const SizedBox(height: AppSpace.block),
        const InfoBox(
          title: 'Crea tu cuenta',
          message:
              'Con una cuenta puedes reportar lo que ves en el río, jugar, '
              'hacer misiones y ganar Gotas XP. Toma un minuto, con tu correo '
              'o con tu cuenta de Google.',
        ),
        const SizedBox(height: AppSpace.md),
        GdrButton(
          label: 'Crear cuenta',
          arrow: true,
          onPressed: () => context.go(AppRoutes.accountRegister),
        ),
        const SizedBox(height: AppSpace.sm),
        GdrButton.secondary(
          label: 'Ya tengo cuenta',
          onPressed: () => context.go(AppRoutes.account),
        ),
        const SizedBox(height: AppSpace.block),
        GdrNavList(items: [_accountSettingsItem(context)]),
      ],
    );
  }
}

class _ProfileBody extends StatelessWidget {
  const _ProfileBody({
    required this.user,
    required this.progress,
    required this.reportsSection,
  });

  final AppUser user;
  final PlayerProgress progress;
  final Widget? reportsSection;

  @override
  Widget build(BuildContext context) {
    final badges = progress.badges;
    // Retos = juegos y trivias de la pestaña Retos (ADR-0028).
    final challenges = progress.gamesCompleted + progress.quizzesCompleted;
    final reportsSection = this.reportsSection;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PlayerHeroCard(
          user: user,
          progress: progress,
          title: user.alias,
          subtitle: user.isGuest ? 'Perfil de invitado' : 'Tu cuenta',
          onTap: () => context.go(AppRoutes.levels),
        ),
        const SizedBox(height: AppSpace.block),
        GdrRow(
          children: [
            GdrMetric(
              value: '${progress.lessonsCompleted}',
              label: 'lecciones',
            ),
            GdrMetric(value: '$challenges', label: 'retos'),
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
        const SizedBox(height: AppSpace.md),
        GdrNavList(
          items: [
            GdrNavItem(
              label: 'Ver niveles',
              icon: AppIcons.waves,
              onTap: () => context.go(AppRoutes.levels),
            ),
            GdrNavItem(
              label: 'Ver todas las insignias',
              icon: AppIcons.medal,
              onTap: () => context.go(AppRoutes.badges),
            ),
          ],
        ),
        if (reportsSection != null) ...[
          const SizedBox(height: AppSpace.block),
          reportsSection,
        ],
        const SizedBox(height: AppSpace.block),
        const SectionTitle('Ajustes'),
        GdrNavList(items: [_accountSettingsItem(context)]),
        const _AdminLink(),
      ],
    );
  }
}

/// "Cuenta y privacidad": alias, correo, contraseña, avisos de crecida,
/// privacidad, salir y eliminar. También para un invitado (los avisos de
/// crecida son para todos).
GdrNavItem _accountSettingsItem(BuildContext context) => GdrNavItem(
  label: 'Cuenta y privacidad',
  icon: AppIcons.settings,
  onTap: () => context.go(AppRoutes.accountSettings),
);

/// Acceso al panel de administración, solo para una cuenta con el rol `admin`
/// (ADR-0029). Para las demás no ocupa lugar.
class _AdminLink extends ConsumerWidget {
  const _AdminLink();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAdmin = ref.watch(myAccountProvider).value?.isAdmin ?? false;
    if (!isAdmin) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.block),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle('Administración'),
          GdrNavList(
            items: [
              GdrNavItem(
                label: 'Panel de administración',
                icon: AppIcons.shield,
                onTap: () => context.go(AppRoutes.admin),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
