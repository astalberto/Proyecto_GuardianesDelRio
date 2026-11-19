import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/core_providers.dart';

/// Cerrar sesión desde Perfil (ADR-0020). En teléfonos compartidos, salir y
/// dejar entrar a otra persona tiene que ser fácil (plan §2.5).
class SignOutViewModel extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  /// Un invitado pierde su avance al salir: la pantalla se lo advierte.
  bool get isGuest => ref.read(signOutUseCaseProvider).isGuest;

  /// Intenta enviar lo que espera en el teléfono antes de salir y devuelve
  /// cuántos avances siguen sin enviarse, para avisarlo (decisión D6).
  Future<int> unsentEvents() async {
    if (state.isLoading) return 0;
    state = const AsyncLoading();
    final unsent = await ref.read(signOutUseCaseProvider).sendPendingEvents();
    if (ref.mounted) state = const AsyncData(null);
    return unsent;
  }

  /// Devuelve `true` si salió. Al salir, el router vuelve a la Bienvenida.
  Future<bool> signOut() async {
    if (state.isLoading) return false;
    state = const AsyncLoading();
    state = await AsyncValue.guard(ref.read(signOutUseCaseProvider).call);
    return !state.hasError;
  }
}

final signOutViewModelProvider =
    NotifierProvider<SignOutViewModel, AsyncValue<void>>(SignOutViewModel.new);
