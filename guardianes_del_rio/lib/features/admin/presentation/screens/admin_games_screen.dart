import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/gdr_card.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/screen_header.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/admin_entities.dart';
import '../viewmodels/admin_viewmodels.dart';
import '../widgets/admin_widgets.dart';

/// Cada juego (actividad), agrupado por su página, con un interruptor para
/// habilitarlo o deshabilitarlo.
class AdminGamesScreen extends ConsumerWidget {
  const AdminGamesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GdrScreen(
      children: [
        const ScreenHeader(
          overline: 'Administración',
          title: 'Juegos',
          backLabel: 'Panel',
          backLocation: AppRoutes.admin,
        ),
        AdminGate(
          builder: (context) => AsyncValueView(
            value: ref.watch(adminGamesViewModelProvider),
            onRetry: () => ref.invalidate(adminGamesViewModelProvider),
            data: (activities) {
              if (activities.isEmpty) {
                return const EmptyView(title: 'No hay juegos cargados');
              }
              final byGame = <String, List<AdminActivity>>{};
              for (final activity in activities) {
                (byGame[activity.gameId] ??= []).add(activity);
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const InfoBox(
                    title: 'Cómo funciona',
                    message:
                        'Un juego deshabilitado deja de ofrecerse en Retos. Si '
                        'se recarga el contenido de la base, vuelven a quedar '
                        'todos habilitados.',
                  ),
                  const SizedBox(height: AppSpace.block),
                  for (final MapEntry(key: gameId, value: games)
                      in byGame.entries) ...[
                    SectionTitle(
                      'Página $gameId',
                      count:
                          '${games.where((g) => g.enabled).length} de '
                          '${games.length} activos',
                    ),
                    for (final activity in games) ...[
                      _ActivityRow(activity: activity),
                      const SizedBox(height: AppSpace.sm),
                    ],
                    const SizedBox(height: AppSpace.md),
                  ],
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ActivityRow extends ConsumerWidget {
  const _ActivityRow({required this.activity});

  final AdminActivity activity;

  Future<void> _toggle(
    BuildContext context,
    WidgetRef ref,
    bool enabled,
  ) async {
    final failure = await ref
        .read(adminGamesViewModelProvider.notifier)
        .setEnabled(activity.activityId, enabled: enabled);
    if (failure != null && context.mounted) {
      showAdminFailure(context, failure, 'No se pudo cambiar.');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = activity.enabled ? 'Habilitado' : 'Deshabilitado';
    return GdrCard.compact(
      child: MergeSemantics(
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(activity.title, style: AppText.titleTile),
                  Text(
                    // El estado también en texto, no solo en el interruptor (§12).
                    '$state · ${activity.activityId}',
                    style: AppText.helper.copyWith(
                      color: activity.enabled
                          ? AppColors.textBody
                          : AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            Switch.adaptive(
              value: activity.enabled,
              activeTrackColor: AppColors.teal,
              onChanged: (enabled) => _toggle(context, ref, enabled),
            ),
          ],
        ),
      ),
    );
  }
}
