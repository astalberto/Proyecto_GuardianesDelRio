import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/entities/account.dart';
import '../../domain/repositories/account_repository.dart';
import '../../error/failure.dart';
import '../api/account_api.dart';
import '../api/api_client.dart';
import '../firebase/firestore_account_source.dart';

/// La propia cuenta en el modo servidor (ADR-0026): lee `users/{uid}` de
/// Firestore y escribe por la API.
///
/// Si `users/{uid}` todavía no existe (recién registrada, o `POST /me` falló
/// sin conexión), lo pide a la API la primera vez que alguien lo escucha en
/// esta ejecución. `POST /me` es idempotente, así que repetirlo no hace daño.
final class AccountRepositoryImpl implements AccountRepository {
  AccountRepositoryImpl(this._api, this._documents);

  final AccountApi _api;
  final FirestoreAccountSource _documents;
  final Set<String> _ensured = {};

  @override
  Stream<Account?> watchAccount(String uid) {
    // Solo se crea si falta desde el principio. Si desaparece después de
    // existir, es que `DELETE /me` lo borró: crearlo otra vez dejaría un
    // perfil de una cuenta eliminada.
    var existed = false;
    return _documents
        .watch(uid)
        .asyncExpand((json) async* {
          if (json != null) {
            existed = true;
            yield accountFromJson(json);
            return;
          }
          yield null;
          // Si POST /me falla, el error llega a quien escucha (Perfil avisa y
          // deja reintentar) en vez de quedar el alias de relleno sin aviso.
          if (!existed) await _ensure(uid);
        })
        .transform(
          StreamTransformer.fromHandlers(
            handleError: (error, stackTrace, sink) => sink.addError(
              error is Failure ? error : ServerFailure('$error'),
              stackTrace,
            ),
          ),
        );
  }

  @override
  Future<Account> updateAlias(String alias) async =>
      accountFromJson(await _call(() => _api.updateAlias(alias)));

  /// `POST /me` es idempotente: si `watchAccount` ya lo creó con un alias
  /// propuesto, el `PATCH` lo reemplaza por el elegido.
  @override
  Future<Account> createProfile(String alias) async {
    await _call(_api.ensure);
    return updateAlias(alias);
  }

  @override
  Future<void> deleteAccount() => _call(_api.delete);

  Future<void> _ensure(String uid) async {
    if (!_ensured.add(uid)) return;
    try {
      await _api.ensure();
    } on ApiException catch (error) {
      _ensured.remove(uid); // lo intenta la próxima pantalla que escuche
      debugPrint('No se pudo crear el perfil: $error');
      throw error.toFailure();
    }
  }

  static Future<T> _call<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on ApiException catch (error) {
      throw error.toFailure();
    }
  }
}

/// `users/{uid}` o la respuesta de `/me` como [Account].
Account accountFromJson(Map<String, dynamic> json) => Account(
  alias: json['alias'] as String? ?? '',
  role: json['role'] as String? ?? 'user',
  provider: json['provider'] as String? ?? '',
);
