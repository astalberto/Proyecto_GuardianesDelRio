import '../entities/account.dart';

/// La propia cuenta (API_CONTRACTS.md §2, ADR-0026). Vive en `core/` porque
/// la usan Inicio y Perfil (el alias) y la Bienvenida (al registrarse), y una
/// feature no importa a otra (regla 4).
///
/// Lee `users/{uid}` de Firestore; los cambios van por la API (`/me`), que
/// valida el alias y borra en cascada. Lanza un `Failure` si algo falla.
abstract interface class AccountRepository {
  /// El perfil de [uid] y cada cambio. `null` mientras no exista: la primera
  /// vez lo crea con `POST /me`.
  Stream<Account?> watchAccount(String uid);

  /// Cambia el alias (`PATCH /me`). Un alias no permitido es un
  /// `ValidationFailure`.
  Future<Account> updateAlias(String alias);

  /// Al registrarse: crea el perfil si falta (`POST /me`) y le pone el apodo
  /// que eligió la persona (`PATCH /me`).
  Future<Account> createProfile(String alias);

  /// Borra la cuenta y todos sus datos (`DELETE /me`).
  Future<void> deleteAccount();
}
