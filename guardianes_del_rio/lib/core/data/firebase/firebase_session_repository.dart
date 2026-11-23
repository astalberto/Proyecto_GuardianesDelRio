import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/app_user.dart';
import '../../domain/repositories/session_repository.dart';
import '../../error/failure.dart';
import '../session/session_stream.dart';

/// Sesión con Firebase Auth (ADR-0020): invitado anónimo o cuenta escolar por
/// correo. Es el único lugar de la app que importa `firebase_auth`.
///
/// Hasta el primer evento de `authStateChanges` el estado es
/// [SessionStatus.unknown]: Firebase todavía está restaurando la sesión
/// guardada, y el router espera en la ruta de carga.
final class FirebaseSessionRepository implements SessionRepository {
  FirebaseSessionRepository(this._auth, this._preferences) {
    _subscription = _auth.authStateChanges().listen((user) {
      _resolved = true;
      if (user != null) _lastUser = _toAppUser(user);
      _changes.add(status);
    });
  }

  static const _welcomeKey = 'welcome_seen_v1';

  /// Alias mientras no exista el generador de alias de D3.
  static const defaultAlias = 'Inti';

  /// Antes de la primera sesión. Ninguna pantalla con sesión lo llega a usar.
  static const _signedOut = AppUser(uid: 'sin-sesion', alias: defaultAlias);

  final FirebaseAuth _auth;
  final SharedPreferences _preferences;
  final StreamController<SessionStatus> _changes =
      StreamController<SessionStatus>.broadcast();
  late final StreamSubscription<User?> _subscription;
  bool _resolved = false;
  AppUser? _lastUser;

  @override
  SessionStatus get status {
    if (!_resolved) return SessionStatus.unknown;
    return _auth.currentUser == null
        ? SessionStatus.signedOut
        : SessionStatus.signedIn;
  }

  @override
  AppUser get currentUser {
    final user = _auth.currentUser;
    return user == null ? _lastUser ?? _signedOut : _toAppUser(user);
  }

  @override
  Stream<SessionStatus> watchSession() =>
      currentThenChanges(() => status, _changes.stream);

  @override
  bool get supportsEmailSignIn => true;

  @override
  Future<AppUser> signInAsGuest() async {
    final existing = _auth.currentUser;
    if (existing != null) return _toAppUser(existing);
    final credential = await _guard(_auth.signInAnonymously);
    return _remember(credential.user);
  }

  @override
  Future<AppUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final credential = await _guard(
      () => _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      ),
    );
    return _remember(credential.user);
  }

  @override
  Future<void> signOut() => _guard(_auth.signOut);

  @override
  bool get hasSeenWelcome => _preferences.getBool(_welcomeKey) ?? false;

  @override
  Future<void> markWelcomeSeen() => _preferences.setBool(_welcomeKey, true);

  Future<void> dispose() async {
    await _subscription.cancel();
    await _changes.close();
  }

  AppUser _remember(User? user) {
    if (user == null) throw const ServerFailure('Firebase no devolvió usuario');
    return _lastUser = _toAppUser(user);
  }

  static AppUser _toAppUser(User user) {
    final name = user.displayName?.trim() ?? '';
    return AppUser(
      uid: user.uid,
      // Solo un alias (CLAUDE.md, regla 7): el admin lo pone al crear la
      // cuenta escolar; el invitado usa el alias provisional.
      alias: name.isEmpty ? defaultAlias : name,
      isGuest: user.isAnonymous,
    );
  }

  /// Convierte los errores del SDK en un `Failure` (CLAUDE.md, regla 10).
  static Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on FirebaseAuthException catch (error) {
      // La pantalla muestra un mensaje amable; el código queda en la consola.
      debugPrint('FirebaseAuth falló: ${error.code} · ${error.message}');
      throw switch (error.code) {
        'network-request-failed' => NetworkFailure(error.code),
        'invalid-credential' ||
        'invalid-email' ||
        'wrong-password' ||
        'user-not-found' ||
        'user-disabled' ||
        'too-many-requests' => AuthFailure(error.code),
        _ => ServerFailure(error.code),
      };
    }
  }
}
