import '../../error/failure.dart';
import '../entities/app_user.dart';
import '../repositories/progress_event_repository.dart';
import '../repositories/session_repository.dart';

// Casos de uso de la sesión. Viven en core/ porque los usan la Bienvenida
// (`auth`) y Perfil (`profile`), y una feature no importa a otra (regla 4).

/// Entra como invitado. Si ya hay sesión, la conserva.
final class SignInAsGuestUseCase {
  const SignInAsGuestUseCase(this._session);

  final SessionRepository _session;

  Future<AppUser> call() => _session.signInAsGuest();
}

/// Entra con una cuenta escolar (correo y contraseña que entrega el docente).
final class SignInWithEmailUseCase {
  const SignInWithEmailUseCase(this._session);

  final SessionRepository _session;

  /// En el modo local no hay cuentas escolares: la app lo explica en vez de
  /// mostrar el formulario.
  bool get isAvailable => _session.supportsEmailSignIn;

  Future<AppUser> call({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim();
    if (cleanEmail.isEmpty || password.isEmpty) {
      throw const ValidationFailure('Faltan el correo o la contraseña');
    }
    if (!cleanEmail.contains('@')) {
      throw const ValidationFailure('El correo no tiene @');
    }
    return _session.signInWithEmail(email: cleanEmail, password: password);
  }
}

/// Cierra la sesión. A un invitado se le advierte antes en la pantalla: su
/// avance queda en esa cuenta de invitado y no se puede recuperar.
final class SignOutUseCase {
  const SignOutUseCase(this._session, this._events);

  final SessionRepository _session;
  final ProgressEventRepository _events;

  bool get isGuest => _session.currentUser.isGuest;

  /// Antes de salir intenta enviar los avances que esperan en el teléfono y
  /// dice cuántos siguen sin enviarse (decisión D6).
  Future<int> sendPendingEvents() async {
    final uid = _session.currentUser.uid;
    try {
      await _events.sendPending(uid);
    } on Object {
      // Lo que no se pudo enviar sigue en la cola: se cuenta abajo.
    }
    return _events.pendingCount(uid);
  }

  Future<void> call() => _session.signOut();
}
