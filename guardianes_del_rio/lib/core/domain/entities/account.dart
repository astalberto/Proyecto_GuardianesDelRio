/// Perfil de la propia cuenta, `users/{uid}` (DATA_MODEL `User`, ADR-0026).
/// Sin correo ni nombre real: viven solo en Firebase Auth.
final class Account {
  const Account({
    required this.alias,
    required this.role,
    required this.provider,
  });

  /// Regulado y validado por la API (`PATCH /me`).
  final String alias;

  /// Copia para la UI del claim `role`: `user` o `admin` (ADR-0028). La API
  /// comprueba el claim del token en cada llamada: esto solo decide qué se ve.
  final String role;

  /// Ve el perfil de administración (ADR-0028).
  bool get isAdmin => role == 'admin';

  /// `password` o `google.com`.
  final String provider;
}
