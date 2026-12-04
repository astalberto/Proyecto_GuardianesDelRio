import '../../domain/entities/account.dart';
import '../../domain/repositories/account_repository.dart';
import '../../error/failure.dart';

/// El modo local no tiene cuentas (ADR-0026): no hay perfil que leer ni
/// cambiar. La app no ofrece estas acciones sin Firebase.
final class NoAccountRepository implements AccountRepository {
  const NoAccountRepository();

  static const _noAccounts = AuthFailure('Las cuentas necesitan Firebase');

  @override
  Stream<Account?> watchAccount(String uid) => Stream.value(null);

  @override
  Future<Account> updateAlias(String alias) => Future.error(_noAccounts);

  @override
  Future<Account> createProfile(String alias) => Future.error(_noAccounts);

  @override
  Future<void> deleteAccount() => Future.error(_noAccounts);
}
