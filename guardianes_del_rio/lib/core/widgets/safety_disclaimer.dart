import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core_providers.dart';
import '../domain/usecases/external_link_usecases.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import 'gdr_button.dart';
import 'gdr_common.dart';

/// El aviso honesto sobre los límites de la información (Alertas y
/// Eco-Datos): lo que ve la app no garantiza que el agua sea segura, y ante
/// una emergencia se llama al ECU 911. Va fijo y es de primer nivel (§2.4).
class SafetyDisclaimer extends StatelessWidget {
  const SafetyDisclaimer({super.key});

  static const message =
      'Esto no garantiza que el agua sea segura. Ante una emergencia, llama '
      'al ECU 911.';

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      InfoBox(
        tone: InfoBoxTone.safety,
        title: 'Antes de acercarte al río',
        message: message,
      ),
      SizedBox(height: AppSpace.sm),
      CallEmergencyButton(),
    ],
  );
}

/// "Llamar al 911": abre el marcador con el número listo. Si el teléfono no
/// puede (una tableta, la web de desarrollo), lo dice.
class CallEmergencyButton extends ConsumerWidget {
  const CallEmergencyButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => GdrButton.secondary(
    label: 'Llamar al 911',
    icon: AppIcons.phone,
    onPressed: () async {
      final opened = await ref.read(openExternalLinkUseCaseProvider)(
        emergencyPhoneUri,
      );
      if (!opened && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No pudimos abrir el marcador. Marca el 911.'),
          ),
        );
      }
    },
  );
}
