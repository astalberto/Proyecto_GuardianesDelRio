import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/core_providers.dart';

/// "Eliminar mi cuenta" (ADR-0026, decisión 6): borra la cuenta y todos sus
/// datos en el servidor y cierra la sesión. La pantalla lo confirma dos
/// veces antes de llamar a [delete].
class DeleteAccountViewModel extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  /// Devuelve `true` si se eliminó. Al cerrarse la sesión, el router vuelve a
  /// la Bienvenida.
  Future<bool> delete() async {
    if (state.isLoading) return false;
    state = const AsyncLoading();
    final deleteAccount = ref.read(deleteAccountUseCaseProvider);
    final result = await AsyncValue.guard(deleteAccount.call);
    if (ref.mounted) state = result;
    return !result.hasError;
  }
}

final deleteAccountViewModelProvider =
    NotifierProvider<DeleteAccountViewModel, AsyncValue<void>>(
      DeleteAccountViewModel.new,
    );
