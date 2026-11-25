import '../entities/account.dart';
import '../repositories/account_repository.dart';
import '../repositories/session_repository.dart';

// Casos de uso de la propia cuenta (ADR-0026). Viven en core/ por la misma
// razón que los de la sesión: los usan varias features (regla 4).

/// Qué le falta a la sesión para una acción que pide cuenta.
enum AccountAccess {
  allowed,

  /// Es un invitado: tiene que crear una cuenta o entrar.
  guest,

  /// Tiene cuenta, pero sin el correo verificado (para reportar).
  unverified,
}

/// Decide si la sesión puede reportar, jugar, ver misiones o insignias
/// (ADR-0026, decisión 3). En el modo local no hay cuentas y todo se guarda
/// en el teléfono, así que no se pide ninguna (ADR-0015).
final class CheckAccountAccessUseCase {
  const CheckAccountAccessUseCase(this._session);

  final SessionRepository _session;

  AccountAccess call({bool needsVerifiedEmail = false}) {
    if (!_session.supportsEmailSignIn) return AccountAccess.allowed;
    final user = _session.currentUser;
    if (user.isGuest) return AccountAccess.guest;
    if (needsVerifiedEmail && !user.isEmailVerified) {
      return AccountAccess.unverified;
    }
    return AccountAccess.allowed;
  }
}

/// El perfil de la cuenta abierta; `null` para un invitado o mientras se crea.
final class WatchAccountUseCase {
  const WatchAccountUseCase(this._accounts, this._session);

  final AccountRepository _accounts;
  final SessionRepository _session;

  Stream<Account?> call() {
    final user = _session.currentUser;
    if (!_session.supportsEmailSignIn || user.isGuest) {
      return Stream.value(null);
    }
    return _accounts.watchAccount(user.uid);
  }
}

/// Cambia el alias. Las reglas (largo, caracteres, palabras) las aplica la
/// API: aquí solo se quitan los espacios de los bordes.
final class UpdateAliasUseCase {
  const UpdateAliasUseCase(this._accounts);

  final AccountRepository _accounts;

  Future<Account> call(String alias) => _accounts.updateAlias(alias.trim());
}

/// "Eliminar mi cuenta": borra la cuenta y todos sus datos en el servidor
/// (`DELETE /me`) y cierra la sesión en el teléfono.
final class DeleteAccountUseCase {
  const DeleteAccountUseCase(this._accounts, this._session);

  final AccountRepository _accounts;
  final SessionRepository _session;

  Future<void> call() async {
    await _accounts.deleteAccount();
    await _session.signOut();
  }
}
