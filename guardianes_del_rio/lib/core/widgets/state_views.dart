import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../error/failure.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'gdr_button.dart';
import 'mascot.dart';

// Estados de carga, vacío y error de toda la app. Cumplen el "error amable" del
// checklist infantil (plan §2.1): nunca hay pantallas técnicas; siempre
// aparecen la mascota, un mensaje en lenguaje de niño y una acción para salir.

/// Pinta un [AsyncValue] de un ViewModel: carga, error con reintento o datos.
///
/// Mientras Riverpod reintenta (ver `appRetryPolicy`) se sigue mostrando la
/// carga. Si ya hubo datos y una recarga falla, se conservan los datos.
class AsyncValueView<T> extends StatelessWidget {
  const AsyncValueView({
    super.key,
    required this.value,
    required this.data,
    this.onRetry,
    this.exitLabel,
    this.exitLocation,
  });

  final AsyncValue<T> value;
  final Widget Function(T value) data;

  /// Normalmente `() => ref.invalidate(miViewModelProvider)`.
  final VoidCallback? onRetry;
  final String? exitLabel;
  final String? exitLocation;

  @override
  Widget build(BuildContext context) {
    if (value.hasValue) return data(value.requireValue);
    if (value.isLoading) return const LoadingView();
    return ErrorView(
      error: value.error!,
      onRetry: onRetry,
      exitLabel: exitLabel,
      exitLocation: exitLocation,
    );
  }
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.message = 'Cargando…'});

  final String message;

  @override
  Widget build(BuildContext context) {
    // "Reducir movimiento" del sistema: sin animación, solo el texto.
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return _StateLayout(
      title: message,
      indicator: reduceMotion
          ? null
          : const SizedBox.square(
              dimension: 28,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: AppColors.teal,
                backgroundColor: AppColors.border,
              ),
            ),
    );
  }
}

class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    required this.title,
    this.message,
    this.actionLabel,
    this.actionLocation,
  }) : assert((actionLabel == null) == (actionLocation == null));

  final String title;
  final String? message;
  final String? actionLabel;
  final String? actionLocation;

  @override
  Widget build(BuildContext context) {
    final (label, location) = (actionLabel, actionLocation);
    return _StateLayout(
      title: title,
      message: message,
      actions: [
        if (label != null && location != null)
          GdrButton(label: label, onPressed: () => context.go(location)),
      ],
    );
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView({
    super.key,
    required this.error,
    this.onRetry,
    this.exitLabel,
    this.exitLocation,
  }) : assert((exitLabel == null) == (exitLocation == null));

  /// Normalmente un `Failure`; cualquier otro error muestra el mensaje
  /// genérico.
  final Object error;
  final VoidCallback? onRetry;
  final String? exitLabel;
  final String? exitLocation;

  @override
  Widget build(BuildContext context) {
    final copy = friendlyError(error);
    final (onRetry, exitLabel, exitLocation) = (
      this.onRetry,
      this.exitLabel,
      this.exitLocation,
    );
    void exit() => context.go(exitLocation!);
    return _StateLayout(
      title: copy.title,
      message: copy.message,
      actions: [
        // Un solo botón primario (plan §2.1): reintentar; salir es secundario.
        if (onRetry != null)
          GdrButton(label: 'Intentar otra vez', onPressed: onRetry),
        if (exitLabel != null)
          onRetry == null
              ? GdrButton(label: exitLabel, onPressed: exit)
              : GdrButton.secondary(label: exitLabel, onPressed: exit),
      ],
    );
  }
}

/// Título y mensaje amables para un error, sin detalles técnicos.
({String title, String message}) friendlyError(Object error) => switch (error) {
  NetworkFailure() => (
    title: 'Parece que no hay conexión',
    message: 'Revisa el wifi o los datos y vuelve a intentarlo.',
  ),
  AuthFailure() => (
    title: 'Tienes que entrar otra vez',
    message: 'Tu sesión terminó. Vuelve a entrar para seguir explorando.',
  ),
  NotFoundFailure() => (
    title: 'No encontramos esto',
    message: 'Puede que ya no esté disponible. Prueba con otra opción.',
  ),
  _ => (
    title: 'Algo no salió bien',
    message: 'No es tu culpa. Inténtalo otra vez en un momento.',
  ),
};

class _StateLayout extends StatelessWidget {
  const _StateLayout({
    required this.title,
    this.message,
    this.indicator,
    this.actions = const [],
  });

  final String title;
  final String? message;
  final Widget? indicator;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final (message, indicator) = (this.message, this.indicator);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.xxxl),
      child: Column(
        children: [
          const Mascot(),
          const SizedBox(height: 16),
          if (indicator != null) ...[indicator, const SizedBox(height: 16)],
          // liveRegion: TalkBack anuncia el cambio de estado sin mover el foco.
          Semantics(
            liveRegion: true,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: AppText.titleCard,
            ),
          ),
          if (message != null) ...[
            const SizedBox(height: 6),
            Text(message, textAlign: TextAlign.center, style: AppText.body),
          ],
          for (final (index, action) in actions.indexed) ...[
            SizedBox(height: index == 0 ? AppSpace.xxl : AppSpace.md),
            SizedBox(width: double.infinity, child: action),
          ],
        ],
      ),
    );
  }
}
