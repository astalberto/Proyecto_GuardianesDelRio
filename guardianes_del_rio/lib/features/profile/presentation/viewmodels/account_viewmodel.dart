import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/core_providers.dart';
import '../../../../core/error/failure.dart';

/// Lo que pasó con la última acción sobre la cuenta.
final class AccountState {
  const AccountState({this.busy = false, this.notice, this.error});

  final bool busy;

  /// Confirmación para mostrar ("Te enviamos un correo…").
  final String? notice;

  /// Por qué falló la última acción.
  final Failure? error;
}

/// Perfil de la propia cuenta (ADR-0026): cambiar el alias, verificar el
/// correo y pedir el correo para cambiar la contraseña.
class AccountViewModel extends Notifier<AccountState> {
  @override
  AccountState build() => const AccountState();

  /// Devuelve `true` si el alias se guardó. Uno no permitido deja un
  /// `ValidationFailure` en [AccountState.error].
  Future<bool> updateAlias(String alias) => _run(() async {
    await ref.read(updateAliasUseCaseProvider)(alias);
    return 'Listo, ahora eres $alias.';
  });

  Future<bool> resendVerification() => _run(() async {
    await ref.read(verifyEmailUseCaseProvider).resend();
    return 'Te enviamos el correo otra vez. Si no lo ves, revisa la carpeta '
        'de correo no deseado.';
  });

  Future<bool> checkVerification() => _run(() async {
    final verified = await ref.read(verifyEmailUseCaseProvider).check();
    return verified
        ? 'Tu correo quedó verificado: ya puedes reportar.'
        : 'Todavía no aparece verificado. Abre el enlace del correo y '
              'vuelve a intentarlo.';
  });

  /// Envía el correo para elegir una contraseña nueva.
  Future<bool> changePassword() => _run(() async {
    await ref.read(sendPasswordResetUseCaseProvider)();
    return 'Te enviamos un correo para elegir una contraseña nueva.';
  });

  void clear() {
    if (!state.busy) state = const AccountState();
  }

  /// Vuelve a leer el perfil, y a crearlo con `POST /me` si falta: después
  /// de que falló sin conexión o con la API dormida.
  void retryProfile() => ref.invalidate(myAccountProvider);

  Future<bool> _run(Future<String> Function() action) async {
    if (state.busy) return false;
    state = const AccountState(busy: true);
    try {
      final notice = await action();
      if (ref.mounted) state = AccountState(notice: notice);
      return true;
    } on Failure catch (failure) {
      if (ref.mounted) state = AccountState(error: failure);
      return false;
    }
  }
}

final accountViewModelProvider =
    NotifierProvider.autoDispose<AccountViewModel, AccountState>(
      AccountViewModel.new,
    );
