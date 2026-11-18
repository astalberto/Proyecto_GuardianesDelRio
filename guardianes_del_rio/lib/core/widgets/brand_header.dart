import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core_providers.dart';
import '../navigation/app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../utils/formatters.dart';
import 'gdr_common.dart';
import 'gdr_pressable.dart';

/// Cabecera de marca (estándar §8.1), presente en todas las pantallas internas.
class BrandHeader extends ConsumerWidget implements PreferredSizeWidget {
  const BrandHeader({super.key});

  static const height = 68.0;

  @override
  Size get preferredSize => const Size.fromHeight(height);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final points = ref.watch(
      playerProgressProvider.select((value) => value.value?.totalPoints ?? 0),
    );
    final amount = formatThousands(points);
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        bottom: false,
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.15,
          child: SizedBox(
            height: height - 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.screen),
              child: Row(
                children: [
                  Expanded(
                    child: GdrPressable(
                      onTap: () => context.go(AppRoutes.home),
                      borderRadius: AppRadius.brMd,
                      semanticLabel: 'Guardianes del Río, ir a Inicio',
                      child: ExcludeSemantics(
                        child: Row(
                          children: [
                            const GdrIconBadge(
                              icon: AppIcons.drop,
                              size: 34,
                              iconSize: 18,
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Guardianes del Río',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppText.titleTile.copyWith(
                                      height: 1.2,
                                    ),
                                  ),
                                  Text(
                                    'Loja, Ecuador',
                                    maxLines: 1,
                                    style: AppText.footnote.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.teal,
                                      height: 1.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpace.xs),
                  GdrPressable(
                    onTap: () => context.go(AppRoutes.profile),
                    pressedScale: 0.96,
                    borderRadius: AppRadius.brPill,
                    semanticLabel: '$amount Gotas XP, ir a tu perfil',
                    child: ExcludeSemantics(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 44),
                        child: Center(
                          widthFactor: 1,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 6,
                            ),
                            decoration: const BoxDecoration(
                              color: AppColors.tint,
                              borderRadius: AppRadius.brPill,
                            ),
                            child: Text('$amount XP', style: AppText.chip),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
