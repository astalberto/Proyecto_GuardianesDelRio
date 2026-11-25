import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/core_providers.dart';
import '../../../../core/error/failure.dart';
import '../../auth_providers.dart';

/// ViewModel de la Bienvenida (ADR-0026): explorar sin cuenta (invitado) o
/// entrar con Google. Crear cuenta y "Ya tengo cuenta" abren su pantalla. El
/// estado dice si está entrando o si falló, para que la pantalla lo explique.
class WelcomeViewModel extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  /// Sin Firebase no hay cuentas: la pantalla lo explica en vez de abrir el
  /// formulario.
  bool get accountsAvailable =>
      ref.read(signInWithEmailUseCaseProvider).isAvailable;

  bool get googleAvailable =>
      ref.read(signInWithGoogleUseCaseProvider).isAvailable;

  /// Explora sin cuenta (invitado) y recuerda que ya vio la Bienvenida.
  /// Devuelve `true` si entró. Sin conexión la primera vez, falla con un
  /// `NetworkFailure`.
  Future<bool> enter() =>
      _enter(() => ref.read(signInAsGuestUseCaseProvider)());

  /// Entra o crea la cuenta con Google. Cerrar la ventana no es un error.
  Future<bool> google() =>
      _enter(() => ref.read(signInWithGoogleUseCaseProvider)());

  Future<bool> _enter(Future<Object?> Function() action) async {
    if (state.isLoading) return false;
    state = const AsyncLoading();
    final completeWelcome = ref.read(completeWelcomeUseCaseProvider);
    try {
      await action();
      await completeWelcome();
      state = const AsyncData(null);
      return true;
    } on CancelledFailure {
      state = const AsyncData(null);
      return false;
    } on Failure catch (failure, stackTrace) {
      state = AsyncError(failure, stackTrace);
      return false;
    }
  }
}

final welcomeViewModelProvider =
    NotifierProvider<WelcomeViewModel, AsyncValue<void>>(WelcomeViewModel.new);
