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

  /// Copia para la UI del claim `role`: `user`, `moderator` o `admin`.
  final String role;

  /// `password` o `google.com`.
  final String provider;
}
