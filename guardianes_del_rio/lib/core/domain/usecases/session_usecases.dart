import '../../error/failure.dart';
import '../entities/app_user.dart';
import '../repositories/account_repository.dart';
import '../repositories/progress_event_repository.dart';
import '../repositories/session_repository.dart';

// Casos de uso de la sesión. Viven en core/ porque los usan la Bienvenida
// (`auth`) y Perfil (`profile`), y una feature no importa a otra (regla 4).

/// Entra como invitado. Si ya hay sesión, la conserva.
final class SignInAsGuestUseCase {
  const SignInAsGuestUseCase(this._session);

  final SessionRepository _session;

  /// Ya hay una sesión abierta (la de un invitado, si está en "Entrar").
  bool get hasSession => _session.status == SessionStatus.signedIn;

  Future<AppUser> call() => _session.signInAsGuest();
}

/// Entra con una cuenta de correo y contraseña (ADR-0026).
final class SignInWithEmailUseCase {
  const SignInWithEmailUseCase(this._session);

  final SessionRepository _session;

  /// En el modo local no hay cuentas: la app lo explica en vez de mostrar el
  /// formulario.
  bool get isAvailable => _session.supportsEmailSignIn;

  Future<AppUser> call({
    required String email,
    required String password,
  }) async {
    final cleanEmail = _checkEmail(email);
    if (password.isEmpty) {
      throw const ValidationFailure('Falta la contraseña');
    }
    return _session.signInWithEmail(email: cleanEmail, password: password);
  }
}

/// Crea una cuenta con correo y contraseña, le pone el apodo elegido y envía
/// el correo de verificación. Desde un invitado vincula la credencial: el
/// `uid` no cambia (ADR-0026).
final class RegisterWithEmailUseCase {
  const RegisterWithEmailUseCase(this._session, this._accounts);

  /// El mínimo de Firebase Auth.
  static const minPasswordLength = 6;

  final SessionRepository _session;
  final AccountRepository _accounts;

  Future<AppUser> call({
    required String alias,
    required String email,
    required String password,
  }) async {
    final cleanAlias = checkAlias(alias);
    final cleanEmail = _checkEmail(email);
    if (password.length < minPasswordLength) {
      throw const ValidationFailure('La contraseña es muy corta');
    }
    final user = await _session.registerWithEmail(
      email: cleanEmail,
      password: password,
    );
    return _withAlias(_accounts, user, cleanAlias);
  }
}

/// Entra o crea la cuenta con Google (ADR-0026). Desde "Crear cuenta" llega
/// con el [alias] elegido; desde la Bienvenida o "Necesitas una cuenta", sin
/// él: una cuenta nueva recibe el que propone el servidor.
final class SignInWithGoogleUseCase {
  const SignInWithGoogleUseCase(this._session, this._accounts);

  final SessionRepository _session;
  final AccountRepository _accounts;

  bool get isAvailable => _session.supportsGoogleSignIn;

  Future<AppUser> call({String? alias}) async {
    // Antes de abrir la ventana de Google: un apodo inválido no crea nada.
    final cleanAlias = alias == null ? null : checkAlias(alias);
    final user = await _session.signInWithGoogle();
    return cleanAlias == null ? user : _withAlias(_accounts, user, cleanAlias);
  }
}

/// Largo y caracteres que acepta la API (`backend/app/services/alias.py`).
/// Se revisan aquí para avisar antes de crear la cuenta; las palabras
/// bloqueadas las revisa solo la API.
const aliasMinLength = 3;
const aliasMaxLength = 20;
final _aliasCharacters = RegExp(r'^[0-9A-Za-zÀ-ÖØ-öø-ÿ _-]+$');

/// El apodo sin espacios de más, o un `ValidationFailure` del campo `alias`.
String checkAlias(String alias) {
  final clean = alias.trim().split(RegExp(r'\s+')).join(' ');
  if (clean.length < aliasMinLength || clean.length > aliasMaxLength) {
    throw const ValidationFailure('Largo del apodo', field: 'alias');
  }
  if (!_aliasCharacters.hasMatch(clean)) {
    throw const ValidationFailure('Caracteres del apodo', field: 'alias');
  }
  return clean;
}

/// Pone el apodo a la cuenta recién creada. La cuenta ya existe, así que un
/// fallo aquí (sin conexión, o una palabra bloqueada) no deshace el registro:
/// queda el apodo que propone el servidor, y la persona lo cambia en Perfil.
Future<AppUser> _withAlias(
  AccountRepository accounts,
  AppUser user,
  String alias,
) async {
  try {
    final account = await accounts.createProfile(alias);
    return user.copyWith(alias: account.alias);
  } on Failure {
    return user;
  }
}

/// "Olvidé mi contraseña" (con el correo escrito) y "Cambiar contraseña"
/// (sin correo: al de la cuenta abierta).
final class SendPasswordResetUseCase {
  const SendPasswordResetUseCase(this._session);

  final SessionRepository _session;

  Future<void> call({String? email}) async => _session.sendPasswordReset(
    email: email == null ? null : _checkEmail(email),
  );
}

/// Reenvía el correo de verificación, o comprueba si ya se verificó.
final class VerifyEmailUseCase {
  const VerifyEmailUseCase(this._session);

  final SessionRepository _session;

  Future<void> resend() => _session.sendEmailVerification();

  /// `true` si el correo ya está verificado.
  Future<bool> check() async => (await _session.refreshUser()).isEmailVerified;
}

String _checkEmail(String email) {
  final clean = email.trim();
  if (clean.isEmpty) throw const ValidationFailure('Falta el correo');
  if (!clean.contains('@')) {
    throw const ValidationFailure('El correo no tiene @');
  }
  return clean;
}

/// Cierra la sesión. A un invitado se le advierte antes en la pantalla: su
/// sesión no se puede recuperar.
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
