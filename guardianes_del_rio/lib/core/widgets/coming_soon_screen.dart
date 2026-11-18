import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'gdr_button.dart';
import 'gdr_card.dart';
import 'gdr_chip.dart';
import 'gdr_common.dart';
import 'mascot.dart';
import 'screen_header.dart';

/// Función que todavía no está disponible. Dice con claridad qué vendrá y
/// ofrece qué hacer mientras tanto, sin simular que ya funciona.
class ComingSoonScreen extends StatelessWidget {
  const ComingSoonScreen({
    super.key,
    required this.overline,
    required this.title,
    required this.message,
    required this.backLabel,
    required this.backLocation,
    required this.actionLabel,
    required this.actionLocation,
    this.steps = const [],
  });

  final String overline;
  final String title;
  final String message;
  final String backLabel;
  final String backLocation;
  final String actionLabel;
  final String actionLocation;

  /// Qué podrás hacer cuando llegue.
  final List<String> steps;

  @override
  Widget build(BuildContext context) {
    return GdrScreen(
      children: [
        ScreenHeader(
          backLabel: backLabel,
          backLocation: backLocation,
          overline: overline,
          title: title,
        ),
        GdrCard.hero(
          child: Column(
            children: [
              const Mascot(size: 88, onDark: true),
              const SizedBox(height: AppSpace.md),
              const GdrChip(
                'Próximamente',
                variant: GdrChipVariant.reward,
                icon: AppIcons.sparkles,
              ),
              const SizedBox(height: AppSpace.md),
              Text(
                message,
                textAlign: TextAlign.center,
                style: AppText.bodyLead.copyWith(color: AppColors.onDarkMuted),
              ),
            ],
          ),
        ),
        if (steps.isNotEmpty)
          GdrCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Cuando esté listo', style: AppText.titleTile),
                for (final step in steps) ...[
                  const SizedBox(height: AppSpace.sm),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        AppIcons.check,
                        size: 18,
                        color: AppColors.teal,
                      ),
                      const SizedBox(width: AppSpace.xs),
                      Expanded(
                        child: Text(
                          step,
                          style: AppText.body.copyWith(
                            color: AppColors.textBody,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        GdrButton(
          label: actionLabel,
          arrow: true,
          onPressed: () => context.go(actionLocation),
        ),
      ],
    );
  }
}
