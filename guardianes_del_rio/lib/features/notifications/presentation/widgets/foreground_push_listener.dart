import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/navigation/app_routes.dart';
import '../../domain/entities/incoming_push.dart';
import '../viewmodels/incoming_push_viewmodel.dart';

/// Envuelve la app con barra (lo pone el router, ADR-0036): con la app
/// abierta, un aviso push no aparece en el sistema, así que se muestra abajo
/// con su acción. Un aviso tocado en la bandeja lleva a su pantalla.
class ForegroundPushListener extends ConsumerWidget {
  const ForegroundPushListener({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(foregroundPushViewModelProvider, (_, next) {
      final push = next.value;
      if (push == null) return;
      final action = _action(push.kind);
      // "Toca para ver qué hacer." es para la bandeja: aquí se toca el botón.
      final text = [push.title, push.body?.replaceAll(_tapHint, '')]
          .whereType<String>()
          .map((part) => part.trim())
          .where((part) => part.isNotEmpty)
          .join('. ');
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(text),
            duration: const Duration(seconds: 8),
            action: action == null
                ? null
                : SnackBarAction(
                    label: action.label,
                    onPressed: () => context.go(action.location),
                  ),
          ),
        );
    });
    ref.listen(openedPushViewModelProvider, (_, next) {
      if (_action(next.value?.kind) case final action?) {
        context.go(action.location);
      }
    });
    return child;
  }

  /// El cierre que el backend pone a los avisos de crecida (`TAP_HINT`).
  static const _tapHint = 'Toca para ver qué hacer.';

  /// Adónde lleva cada aviso: una alerta, a "Qué hacer" en Eco-Datos; un
  /// reporte, a la lista de reportes.
  static ({String label, String location})? _action(PushKind? kind) =>
      switch (kind) {
        PushKind.floodAlert => (
          label: 'Ver qué hacer',
          location: AppRoutes.waterQuality,
        ),
        PushKind.reportStatus => (
          label: 'Ver mis reportes',
          location: AppRoutes.reports,
        ),
        PushKind.other || null => null,
      };
}
