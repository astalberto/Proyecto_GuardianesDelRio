import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/core_providers.dart';
import '../../auth_providers.dart';

/// ViewModel de la Bienvenida: entra como invitado (ADR-0020). El estado dice
/// si está entrando o si falló, para que la pantalla lo explique.
class WelcomeViewModel extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  /// Sin Firebase no hay cuentas escolares: la pantalla lo explica en vez de
  /// abrir el formulario.
  bool get schoolAccountsAvailable =>
      ref.read(signInWithEmailUseCaseProvider).isAvailable;

  /// Entra como invitado y recuerda que ya vio la Bienvenida. Devuelve `true`
  /// si entró. Sin conexión la primera vez, falla con un `NetworkFailure`.
  Future<bool> enter() async {
    if (state.isLoading) return false;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(signInAsGuestUseCaseProvider)();
      await ref.read(completeWelcomeUseCaseProvider)();
    });
    return !state.hasError;
  }
}

final welcomeViewModelProvider =
    NotifierProvider<WelcomeViewModel, AsyncValue<void>>(WelcomeViewModel.new);
