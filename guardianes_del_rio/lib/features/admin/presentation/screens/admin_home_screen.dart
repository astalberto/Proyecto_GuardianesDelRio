import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/gdr_card.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/screen_header.dart';
import '../widgets/admin_widgets.dart';

/// Panel de administración (ADR-0028): lo que puede hacer un admin.
class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return GdrScreen(
      children: [
        const ScreenHeader(
          overline: 'Administración',
          title: 'Panel de administración',
          description: 'Revisa reportes y cuentas, y ajusta los juegos.',
          backLabel: 'Perfil',
          backLocation: AppRoutes.profile,
        ),
        AdminGate(
          builder: (context) => const Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Section(
                icon: AppIcons.reports,
                title: 'Reportes',
                detail: 'Ver todos los reportes y eliminarlos.',
                location: AppRoutes.adminReports,
              ),
              SizedBox(height: AppSpace.md),
              _Section(
                icon: AppIcons.profile,
                title: 'Usuarios',
                detail: 'Ver todas las cuentas y eliminarlas.',
                location: AppRoutes.adminUsers,
              ),
              SizedBox(height: AppSpace.md),
              _Section(
                icon: AppIcons.play,
                title: 'Juegos',
                detail: 'Habilitar o deshabilitar cada juego.',
                location: AppRoutes.adminGames,
              ),
              SizedBox(height: AppSpace.md),
              _Section(
                icon: AppIcons.book,
                title: 'Preguntas de los quizzes',
                detail: 'Ver y editar las preguntas de cada lección.',
                location: AppRoutes.adminQuizzes,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.icon,
    required this.title,
    required this.detail,
    required this.location,
  });

  final IconData icon;
  final String title;
  final String detail;
  final String location;

  @override
  Widget build(BuildContext context) {
    return GdrCard.compact(
      onTap: () => context.go(location),
      child: Row(
        children: [
          GdrIconBadge(icon: icon),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.titleTile),
                Text(detail, style: AppText.helper),
              ],
            ),
          ),
          const Icon(
            AppIcons.chevronRight,
            size: 20,
            color: AppColors.textMuted,
          ),
        ],
      ),
    );
  }
}
