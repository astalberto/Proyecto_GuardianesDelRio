import 'dart:async';

import 'package:guardianes_del_rio/core/domain/entities/account.dart';
import 'package:guardianes_del_rio/core/domain/repositories/account_repository.dart';
import 'package:guardianes_del_rio/core/error/failure.dart';

/// Perfil en memoria, como lo dejaría la API (ADR-0026). Rechaza un alias
/// con `@` como lo haría `PATCH /me`.
final class FakeAccountRepository implements AccountRepository {
  FakeAccountRepository({
    String alias = 'Colibrí 4821',
    String role = 'user',
    this.deleteFailure,
  }) : _account = Account(alias: alias, role: role, provider: 'password');

  Account _account;
  final StreamController<Account?> _changes =
      StreamController<Account?>.broadcast();

  /// Si no es `null`, eliminar la cuenta lanza este error.
  final Failure? deleteFailure;

  int deletes = 0;

  @override
  Stream<Account?> watchAccount(String uid) async* {
    yield _account;
    yield* _changes.stream;
  }

  @override
  Future<Account> updateAlias(String alias) async {
    if (alias.contains('@') || alias.length < 3) {
      throw const ValidationFailure('invalid_alias');
    }
    _account = Account(
      alias: alias,
      role: _account.role,
      provider: _account.provider,
    );
    _changes.add(_account);
    return _account;
  }

  @override
  Future<void> deleteAccount() async {
    if (deleteFailure case final failure?) throw failure;
    deletes++;
  }
}
