import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_card.dart';
import '../../../../core/widgets/gdr_chip.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/admin_entities.dart';
import '../viewmodels/admin_viewmodels.dart';
import '../widgets/admin_widgets.dart';

/// Todas las cuentas: alias, rol y cómo entran. Nunca el correo (regla 7).
class AdminUsersScreen extends ConsumerWidget {
  const AdminUsersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GdrScreen(
      children: [
        const ScreenHeader(
          overline: 'Administración',
          title: 'Usuarios',
          backLabel: 'Panel',
          backLocation: AppRoutes.admin,
        ),
        AdminGate(
          builder: (context) => AsyncValueView(
            value: ref.watch(adminUsersViewModelProvider),
            onRetry: () => ref.invalidate(adminUsersViewModelProvider),
            data: (users) => users.isEmpty
                ? const EmptyView(title: 'Todavía no hay cuentas')
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        users.length == 1
                            ? '1 cuenta'
                            : '${users.length} cuentas',
                        style: AppText.helper,
                      ),
                      const SizedBox(height: AppSpace.sm),
                      for (final user in users) ...[
                        _UserCard(user: user),
                        const SizedBox(height: AppSpace.md),
                      ],
                      const InfoBox(
                        tone: InfoBoxTone.safety,
                        title: 'Sin datos personales',
                        message:
                            'Aquí no se ve el correo de nadie: solo su alias. '
                            'Las cuentas de invitado no aparecen.',
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

class _UserCard extends ConsumerWidget {
  const _UserCard({required this.user});

  final AdminUser user;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final confirmed = await confirmAdminAction(
      context,
      title: '¿Eliminar la cuenta de ${user.alias}?',
      message:
          'Se borran su alias, sus Gotas XP, su progreso y sus reportes, y ya '
          'no podrá entrar con esta cuenta. No se puede deshacer.',
      confirmLabel: 'Eliminar cuenta',
    );
    if (!confirmed || !context.mounted) return;
    final failure = await ref
        .read(adminUsersViewModelProvider.notifier)
        .delete(user.uid);
    if (failure != null && context.mounted) {
      showAdminFailure(context, failure, 'No se pudo eliminar.');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final createdAt = user.createdAt;
    return GdrCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(user.alias, style: AppText.titleTile)),
              GdrChip(
                user.isAdmin ? 'Admin' : 'Usuario',
                variant: user.isAdmin
                    ? GdrChipVariant.reward
                    : GdrChipVariant.info,
              ),
            ],
          ),
          const SizedBox(height: AppSpace.xxs),
          Text(
            [
              user.provider == 'google.com'
                  ? 'Entra con Google'
                  : 'Entra con correo',
              if (createdAt != null) 'desde el ${formatLongDate(createdAt)}',
            ].join(' · '),
            style: AppText.helper,
          ),
          const SizedBox(height: AppSpace.sm),
          GdrTextLink(
            label: 'Eliminar cuenta',
            color: AppColors.textMuted,
            onPressed: () => _delete(context, ref),
          ),
        ],
      ),
    );
  }
}
