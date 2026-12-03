import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/gdr_button.dart';
import '../../../../core/widgets/gdr_chip.dart';
import '../../../../core/widgets/state_views.dart';
import '../../admin_providers.dart';
import '../../domain/usecases/admin_usecases.dart';

/// Muestra [builder] solo a un admin; a cualquier otra cuenta le explica que
/// la sección no es para ella. Es solo lo que se ve: la API vuelve a comprobar
/// el rol en cada llamada (ADR-0029).
class AdminGate extends ConsumerWidget {
  const AdminGate({super.key, required this.builder});

  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(isAdminProvider)) {
      AsyncData(value: true) => builder(context),
      AsyncData() || AsyncError() => const EmptyView(
        title: 'Solo para administradores',
        message: 'Esta sección es para quienes administran la app.',
        actionLabel: 'Volver a Perfil',
        actionLocation: AppRoutes.profile,
      ),
      _ => const LoadingView(),
    };
  }
}

/// Confirmación antes de borrar: la acción arriba y "quedarse" abajo, como en
/// "Eliminar mi cuenta".
Future<bool> confirmAdminAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
}) async {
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
            Text(title, style: AppText.titleCard),
            const SizedBox(height: AppSpace.xs),
            Text(message, style: AppText.bodyLead),
            const SizedBox(height: AppSpace.xxl),
            GdrButton(
              label: confirmLabel,
              onPressed: () => Navigator.of(sheetContext).pop(true),
            ),
            const SizedBox(height: AppSpace.sm),
            GdrButton.secondary(
              label: 'Cancelar',
              onPressed: () => Navigator.of(sheetContext).pop(false),
            ),
          ],
        ),
      ),
    ),
  );
  return confirmed ?? false;
}

/// Hoja para elegir el nuevo estado de un reporte: todos los de la
/// moderación menos el que ya tiene. `null` si se cierra sin elegir.
Future<String?> chooseReportStatus(BuildContext context, String current) =>
    showModalBottomSheet<String>(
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
              Text('Cambiar estado', style: AppText.titleCard),
              const SizedBox(height: AppSpace.xs),
              Text(
                'Ahora está en "${reportStatusLabel(current)}". '
                'Quien lo hizo verá el cambio en "Mis reportes".',
                style: AppText.bodyLead,
              ),
              const SizedBox(height: AppSpace.xxl),
              for (final status in moderationStatuses)
                if (status != current) ...[
                  GdrButton.secondary(
                    label: reportStatusLabel(status),
                    onPressed: () => Navigator.of(sheetContext).pop(status),
                  ),
                  const SizedBox(height: AppSpace.sm),
                ],
            ],
          ),
        ),
      ),
    );

/// Qué pasa al pasar un reporte a [status], para la confirmación.
String moderationConsequence(String status) => switch (status) {
  'in_review' => 'Queda marcado como que lo estás revisando.',
  'approved' =>
    'Queda aprobado. Si lo hizo una cuenta, recibe el reconocimiento por '
        'reportar, una sola vez.',
  'resolved' => 'Queda como atendido: el problema ya se resolvió.',
  'rejected' => 'Queda como no publicado: no se mostrará a nadie más.',
  _ => '',
};

/// Explica en una barra inferior por qué no se pudo.
void showAdminFailure(BuildContext context, Failure failure, String what) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('$what ${adminFailureMessage(failure)}')),
  );
}

/// Un mensaje claro para cada error que puede dar la administración.
String adminFailureMessage(Failure failure) => switch (failure) {
  ValidationFailure(message: 'cannot_delete_self') =>
    'Tu propia cuenta se borra desde Perfil, con "Eliminar mi cuenta".',
  ValidationFailure(message: 'invalid_text') =>
    'La pregunta necesita un texto de hasta 300 caracteres.',
  ValidationFailure(message: 'invalid_options') =>
    'Necesita de 2 a 6 opciones, ninguna vacía.',
  ValidationFailure(message: 'invalid_correct_index') =>
    'Marca cuál opción es la correcta.',
  ValidationFailure(message: 'invalid_status') =>
    'Elige uno de los estados de la lista.',
  NotFoundFailure() => 'Ya no existe: quizá alguien lo borró antes.',
  AuthFailure() => 'Tu cuenta ya no es de administrador.',
  _ => friendlyError(failure).message,
};

/// Nombre en español de una categoría de reporte.
String reportCategoryLabel(String id) => switch (id) {
  'trash' => 'Basura',
  'sewage' => 'Aguas sucias',
  'debris' => 'Escombros',
  'smell' => 'Mal olor',
  'flood' => 'Inundación',
  'landslide' => 'Deslave',
  _ => id,
};

/// Estados de un reporte, en el orden de la moderación.
const reportStatuses = [
  'received',
  'in_review',
  'approved',
  'resolved',
  'rejected',
];

String reportStatusLabel(String id) => switch (id) {
  'received' => 'Recibido',
  'in_review' => 'En revisión',
  'approved' => 'Aprobado',
  'resolved' => 'Atendido',
  'rejected' => 'No publicado',
  _ => id,
};

/// Estado del reporte en texto, nunca solo en color (§12).
class AdminStatusChip extends StatelessWidget {
  const AdminStatusChip(this.status, {super.key});

  final String status;

  @override
  Widget build(BuildContext context) => GdrChip(
    reportStatusLabel(status),
    variant: switch (status) {
      'approved' || 'resolved' => GdrChipVariant.success,
      'rejected' => GdrChipVariant.locked,
      _ => GdrChipVariant.info,
    },
  );
}
