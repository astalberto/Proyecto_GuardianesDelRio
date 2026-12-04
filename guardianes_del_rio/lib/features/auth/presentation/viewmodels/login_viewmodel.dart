import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/core_providers.dart';
import '../../../../core/domain/repositories/session_repository.dart';
import '../../../../core/domain/usecases/session_usecases.dart';
import '../../../../core/error/failure.dart';
import '../../auth_providers.dart';

/// Entrar con una cuenta que ya existe o crear una nueva.
enum AccountMode { signIn, register }

/// Estado de la pantalla de cuenta (ADR-0026).
final class LoginState {
  const LoginState({
    this.mode = AccountMode.signIn,
    this.submitting = false,
    this.error,
    this.resetSent = false,
  });

  final AccountMode mode;
  final bool submitting;

  /// Por qué no se pudo entrar o registrar; `null` si no hubo error.
  final Failure? error;

  /// Ya se envió el correo de "Olvidé mi contraseña".
  final bool resetSent;

  /// El mismo modo con un resultado nuevo: lo que no se pasa vuelve a su
  /// valor inicial (sin enviar, sin error).
  LoginState next({
    bool submitting = false,
    Failure? error,
    bool resetSent = false,
  }) => LoginState(
    mode: mode,
    submitting: submitting,
    error: error,
    resetSent: resetSent,
  );
}

/// ViewModel de "Entrar / Crear cuenta": correo y contraseña, Google y
/// "Olvidé mi contraseña". Desde un invitado, registrarse vincula su sesión.
class LoginViewModel extends Notifier<LoginState> {
  LoginViewModel(this.initialMode);

  /// Con qué pestaña se abre: "Crear cuenta" llega con `?modo=crear`.
  final AccountMode initialMode;

  @override
  LoginState build() => LoginState(mode: initialMode);

  /// Lo que pide Firebase Auth, para la ayuda del campo.
  static const minPasswordLength = RegisterWithEmailUseCase.minPasswordLength;

  bool get googleAvailable =>
      ref.read(signInWithGoogleUseCaseProvider).isAvailable;

  /// Quien llega desde "Necesitas una cuenta" ya tiene una sesión de
  /// invitado: el botón de volver lleva a Inicio, no a la Bienvenida.
  bool get hasGuestSession =>
      ref.read(sessionRepositoryProvider).status == SessionStatus.signedIn;

  void setMode(AccountMode mode) {
    if (state.submitting || state.mode == mode) return;
    state = LoginState(mode: mode);
  }

  /// Lo que acepta la API para el apodo, para la ayuda del campo.
  static const minAliasLength = aliasMinLength;
  static const maxAliasLength = aliasMaxLength;

  /// Entra o crea la cuenta, según el modo. Al crearla, con el [alias]
  /// elegido. Devuelve `true` si entró.
  Future<bool> submit({
    required String email,
    required String password,
    String alias = '',
  }) => _enter(
    () => state.mode == AccountMode.register
        ? ref.read(registerWithEmailUseCaseProvider)(
            alias: alias,
            email: email,
            password: password,
          )
        : ref.read(signInWithEmailUseCaseProvider)(
            email: email,
            password: password,
          ),
  );

  /// Al crear la cuenta con Google también se pide el apodo. Devuelve `true`
  /// si entró. Cerrar la ventana de Google no es un error.
  Future<bool> google({String alias = ''}) => _enter(
    () => ref.read(signInWithGoogleUseCaseProvider)(
      alias: state.mode == AccountMode.register ? alias : null,
    ),
  );

  /// "Olvidé mi contraseña" con el correo escrito.
  Future<void> resetPassword(String email) async {
    if (state.submitting) return;
    state = state.next(submitting: true);
    try {
      await ref.read(sendPasswordResetUseCaseProvider)(email: email);
      if (ref.mounted) state = state.next(resetSent: true);
    } on Failure catch (failure) {
      if (ref.mounted) state = state.next(error: failure);
    }
  }

  Future<bool> _enter(Future<Object?> Function() action) async {
    if (state.submitting) return false;
    state = state.next(submitting: true);
    // Se lee antes: al entrar, el router puede cerrar esta pantalla (y este
    // ViewModel) antes de que termine.
    final completeWelcome = ref.read(completeWelcomeUseCaseProvider);
    try {
      await action();
      await completeWelcome();
      if (ref.mounted) state = state.next();
      return true;
    } on CancelledFailure {
      if (ref.mounted) state = state.next();
      return false;
    } on Failure catch (failure) {
      if (ref.mounted) state = state.next(error: failure);
      return false;
    }
  }
}

final loginViewModelProvider = NotifierProvider.autoDispose
    .family<LoginViewModel, LoginState, AccountMode>(LoginViewModel.new);
