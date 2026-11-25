import '../entities/app_user.dart';

/// Estado de la sesión. [unknown] dura solo lo que tarda Firebase en
/// restaurar la sesión guardada al abrir la app (ADR-0020).
enum SessionStatus { unknown, signedOut, signedIn }

/// Sesión del usuario: el único contrato de sesión de la app (ADR-0020 y
/// ADR-0026, API_CONTRACTS.md §2). Lo implementan `FirebaseSessionRepository`
/// y, en el modo local, `LocalSessionRepository`.
///
/// Entrar, registrarse y salir lanzan un `Failure` si algo falla.
abstract interface class SessionRepository {
  SessionStatus get status;

  /// Usuario de la sesión. Sin sesión, el último que la tuvo, para que una
  /// pantalla que se está cerrando no falle.
  AppUser get currentUser;

  /// Estado actual y cada cambio posterior.
  Stream<SessionStatus> watchSession();

  /// Usuario actual y cada cambio, también los que no cambian el estado:
  /// vincular un invitado o verificar el correo.
  Stream<AppUser> watchUser();

  /// Si hay cuentas (correo y contraseña). En el modo local no: todo queda en
  /// el teléfono, sin cuenta.
  bool get supportsEmailSignIn;

  /// Si se puede entrar con Google.
  bool get supportsGoogleSignIn;

  /// Entra como invitado. Si ya hay sesión, la conserva.
  Future<AppUser> signInAsGuest();

  Future<AppUser> signInWithEmail({
    required String email,
    required String password,
  });

  /// Crea una cuenta con correo y contraseña y envía el correo de
  /// verificación. Desde un invitado, vincula la credencial: el `uid` no
  /// cambia. Si el correo ya tiene cuenta, `AccountExistsFailure`.
  Future<AppUser> registerWithEmail({
    required String email,
    required String password,
  });

  /// Entra o crea la cuenta con Google; desde un invitado, la vincula. Si la
  /// persona cierra la ventana, `CancelledFailure`.
  Future<AppUser> signInWithGoogle();

  /// Envía el correo para elegir una contraseña nueva. Sin [email], al de la
  /// cuenta abierta.
  Future<void> sendPasswordReset({String? email});

  Future<void> sendEmailVerification();

  /// Vuelve a leer la cuenta (por ejemplo, después de abrir el enlace de
  /// verificación) y renueva el token para que la API lo vea.
  Future<AppUser> refreshUser();

  Future<void> signOut();

  bool get hasSeenWelcome;

  Future<void> markWelcomeSeen();
}
