import '../entities/app_user.dart';

/// Estado de la sesión. [unknown] dura solo lo que tarda Firebase en
/// restaurar la sesión guardada al abrir la app (ADR-0020).
enum SessionStatus { unknown, signedOut, signedIn }

/// Sesión del usuario: el único contrato de sesión de la app (ADR-0020,
/// API_CONTRACTS.md §2). Lo implementan `FirebaseSessionRepository` y, en el
/// modo local, `LocalSessionRepository`.
///
/// Entrar y salir lanzan un `Failure` si algo falla.
abstract interface class SessionRepository {
  SessionStatus get status;

  /// Usuario de la sesión. Sin sesión, el último que la tuvo, para que una
  /// pantalla que se está cerrando no falle.
  AppUser get currentUser;

  /// Estado actual y cada cambio posterior.
  Stream<SessionStatus> watchSession();

  /// Si se puede entrar con una cuenta escolar (correo y contraseña).
  bool get supportsEmailSignIn;

  /// Entra como invitado. Si ya hay sesión, la conserva.
  Future<AppUser> signInAsGuest();

  Future<AppUser> signInWithEmail({
    required String email,
    required String password,
  });

  Future<void> signOut();

  bool get hasSeenWelcome;

  Future<void> markWelcomeSeen();
}
