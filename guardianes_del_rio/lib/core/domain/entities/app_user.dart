/// Persona que usa la app. Solo datos mínimos (regla 7): el alias sale de
/// `users/{uid}` (ADR-0026), nunca del correo ni del nombre de Google.
final class AppUser {
  const AppUser({
    required this.uid,
    required this.alias,
    this.isGuest = true,
    this.isEmailVerified = false,
    this.hasPassword = false,
    this.photoUrl,
  });

  final String uid;
  final String alias;

  /// Invitado: sesión anónima (o el invitado local del modo local). Solo ve
  /// lo informativo (ADR-0026).
  final bool isGuest;

  /// Una cuenta de Google ya llega verificada; una de correo, al abrir el
  /// enlace del correo de verificación. Reportar lo exige.
  final bool isEmailVerified;

  /// La cuenta entra con correo y contraseña, así que puede cambiarla.
  final bool hasPassword;

  /// Foto de la cuenta de Google, solo para la propia persona en Perfil.
  final String? photoUrl;

  AppUser copyWith({String? alias}) => AppUser(
    uid: uid,
    alias: alias ?? this.alias,
    isGuest: isGuest,
    isEmailVerified: isEmailVerified,
    hasPassword: hasPassword,
    photoUrl: photoUrl,
  );
}
