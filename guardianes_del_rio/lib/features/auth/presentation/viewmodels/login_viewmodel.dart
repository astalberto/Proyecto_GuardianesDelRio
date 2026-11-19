import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/core_providers.dart';
import '../../../../core/error/failure.dart';
import '../../auth_providers.dart';

/// Estado del ingreso con cuenta escolar.
final class LoginState {
  const LoginState({this.submitting = false, this.error});

  final bool submitting;

  /// Por qué no se pudo entrar; `null` si no hubo error.
  final Failure? error;
}

/// ViewModel del ingreso con cuenta escolar (correo y contraseña que crea un
/// admin; ADR-0020).
class LoginViewModel extends Notifier<LoginState> {
  @override
  LoginState build() => const LoginState();

  /// Devuelve `true` si entró.
  Future<bool> submit({required String email, required String password}) async {
    if (state.submitting) return false;
    state = const LoginState(submitting: true);
    try {
      await ref.read(signInWithEmailUseCaseProvider)(
        email: email,
        password: password,
      );
      await ref.read(completeWelcomeUseCaseProvider)();
      state = const LoginState();
      return true;
    } on Failure catch (failure) {
      state = LoginState(error: failure);
      return false;
    }
  }
}

final loginViewModelProvider = NotifierProvider<LoginViewModel, LoginState>(
  LoginViewModel.new,
);
