import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/entities/account.dart';
import '../../domain/repositories/account_repository.dart';
import '../../error/failure.dart';
import '../api/account_api.dart';
import '../api/api_client.dart';
import '../firebase/firestore_account_source.dart';
import '../local/pending_alias_source.dart';

/// La propia cuenta en el modo servidor (ADR-0026): lee `users/{uid}` de
/// Firestore y escribe por la API.
///
/// Si `users/{uid}` todavía no existe (recién registrada, o `POST /me` falló
/// sin conexión), lo pide a la API la primera vez que alguien lo escucha en
/// esta ejecución. `POST /me` es idempotente, así que repetirlo no hace daño.
///
/// El apodo elegido al registrarse se guarda en el teléfono hasta que la API
/// lo recibe (ADR-0043): con la API dormida, el registro termina antes.
final class AccountRepositoryImpl implements AccountRepository {
  AccountRepositoryImpl(
    this._api,
    this._documents,
    this._pendingAlias, {
    required this._signedInUid,
  });

  final AccountApi _api;
  final FirestoreAccountSource _documents;
  final PendingAliasSource _pendingAlias;
  final String? Function() _signedInUid;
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
            await _sendPendingAlias(uid);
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
  Future<Account> updateAlias(String alias) async {
    final account = accountFromJson(await _call(() => _api.updateAlias(alias)));
    await _forgetPendingAlias();
    return account;
  }

  /// `POST /me` es idempotente: si `watchAccount` ya lo creó con un alias
  /// propuesto, el `PATCH` lo reemplaza por el elegido.
  @override
  Future<Account> createProfile(String alias) async {
    // Primero se guarda: si la API no responde, se envía después.
    final uid = _signedInUid();
    if (uid != null) await _pendingAlias.save(uid, alias);
    await _call(_api.ensure);
    try {
      return await updateAlias(alias);
    } on ValidationFailure {
      // La API no lo permite: queda el que propuso y no se vuelve a intentar.
      await _forgetPendingAlias();
      rethrow;
    }
  }

  @override
  Future<void> deleteAccount() async {
    await _call(_api.delete);
    await _forgetPendingAlias();
  }

  Future<void> _ensure(String uid) async {
    if (!_ensured.add(uid)) return;
    try {
      await _api.ensure();
    } on ApiException catch (error) {
      _ensured.remove(uid); // lo intenta la próxima pantalla que escuche
      debugPrint('No se pudo crear el perfil: $error');
      throw error.toFailure();
    }
    await _sendPendingAlias(uid);
  }

  /// Pone el apodo que quedó sin enviar. Si falla otra vez no es un error de
  /// la cuenta, que ya existe: espera a la próxima vez que se lea.
  Future<void> _sendPendingAlias(String uid) async {
    final alias = _pendingAlias.read(uid);
    if (alias == null) return;
    try {
      await _api.updateAlias(alias);
      await _pendingAlias.clear(uid);
    } on ApiException catch (error) {
      if (!error.isTemporary) await _pendingAlias.clear(uid);
      debugPrint('El apodo elegido sigue sin guardarse: $error');
    }
  }

  Future<void> _forgetPendingAlias() async {
    final uid = _signedInUid();
    if (uid != null) await _pendingAlias.clear(uid);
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
