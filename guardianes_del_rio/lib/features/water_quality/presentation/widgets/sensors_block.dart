import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/core_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_card.dart';
import '../../../../core/widgets/gdr_common.dart';
import '../../../../core/widgets/section_title.dart';

/// Plataforma HydroMet de la Universidad Nacional de Loja: la red que sí mide
/// los ríos con sensores. Solo se enlaza; no tiene una API pública (ADR-0031).
final hydroMetUri = Uri.parse('https://redhidro.unl.edu.ec/');

/// Qué sensores hay en los ríos y por qué la app no muestra sus lecturas (D5).
/// Dice quién los tiene y enlaza su página, en vez de prometer datos que no
/// llegan.
class SensorsBlock extends ConsumerWidget {
  const SensorsBlock({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SectionTitle('Sensores en los ríos'),
      GdrCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const GdrIconBadge(icon: AppIcons.data),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: Text(
                    'La Universidad Nacional de Loja mide con sensores el '
                    'nivel y el caudal del agua en puntos de la ciudad, en su '
                    'red HydroMet.',
                    style: AppText.body.copyWith(color: AppColors.textBody),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.sm),
            Text(
              'Esta app todavía no recibe esas lecturas ni mide la calidad del '
              'agua, así que aquí no verás valores de sensores.',
              style: AppText.body,
            ),
            GdrTextLink(
              label: 'Abrir HydroMet, de la UNL',
              arrow: true,
              onPressed: () async {
                final opened = await ref.read(openExternalLinkUseCaseProvider)(
                  hydroMetUri,
                );
                if (!opened && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('No pudimos abrir la página de HydroMet.'),
                    ),
                  );
                }
              },
            ),
          ],
        ),
      ),
    ],
  );
}
