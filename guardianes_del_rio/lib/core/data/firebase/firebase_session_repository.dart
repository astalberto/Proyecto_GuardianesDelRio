import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/app_user.dart';
import '../../domain/repositories/session_repository.dart';
import '../../error/failure.dart';
import '../session/session_stream.dart';
import 'google_sign_in_source.dart';

/// Sesión con Firebase Auth (ADR-0020 y ADR-0026): invitado anónimo, cuenta
/// con correo y contraseña o con Google. Es el único lugar de la app que
/// importa `firebase_auth`.
///
/// Hasta el primer evento de `userChanges` el estado es
/// [SessionStatus.unknown]: Firebase todavía está restaurando la sesión
/// guardada, y el router espera en la ruta de carga.
///
/// Registrarse o entrar con Google desde un invitado vincula la credencial
/// (`linkWithCredential`), así que el `uid` no cambia. Si esa cuenta ya
/// existía, se entra en ella: un invitado no tiene avance que perder.
final class FirebaseSessionRepository implements SessionRepository {
  FirebaseSessionRepository(this._auth, this._preferences, {this.google}) {
    // El idioma de los correos que manda Firebase: el de verificar la cuenta y
    // el de la contraseña. Sin esto llegan en el idioma del proyecto.
    _auth.setLanguageCode('es').ignore();
    // userChanges, no authStateChanges: también avisa al vincular un invitado
    // o al verificar el correo.
    _subscription = _auth.userChanges().listen((user) {
      _resolved = true;
      if (user != null) _lastUser = _toAppUser(user);
      _changes.add(status);
      _users.add(currentUser);
    });
  }

  static const _welcomeKey = 'welcome_seen_v1';

  /// Alias del invitado: no tiene perfil.
  static const guestAlias = 'Anónimo';

  /// Alias de una cuenta mientras llega `users/{uid}` con su apodo. Distinto
  /// del invitado, para que una cuenta no parezca de invitado si tarda.
  static const accountAlias = 'Guardián';

  /// Antes de la primera sesión. Ninguna pantalla con sesión lo llega a usar.
  static const _signedOut = AppUser(uid: 'sin-sesion', alias: guestAlias);

  final FirebaseAuth _auth;
  final SharedPreferences _preferences;

  /// `null` si falta `GOOGLE_SERVER_CLIENT_ID`: Google no se ofrece.
  final GoogleSignInSource? google;

  final StreamController<SessionStatus> _changes =
      StreamController<SessionStatus>.broadcast();
  final StreamController<AppUser> _users =
      StreamController<AppUser>.broadcast();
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
  Stream<AppUser> watchUser() =>
      currentThenChanges(() => currentUser, _users.stream);

  @override
  bool get supportsEmailSignIn => true;

  /// En la web de desarrollo, con la ventana de Firebase; en el teléfono,
  /// con `google_sign_in` (`kIsWeb` se queda en esta capa, CLAUDE.md).
  @override
  bool get supportsGoogleSignIn => kIsWeb || google != null;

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
  Future<AppUser> registerWithEmail({
    required String email,
    required String password,
  }) async {
    final guest = _guest;
    final result = await _guard(
      () => guest != null
          ? guest.linkWithCredential(
              EmailAuthProvider.credential(
                email: email.trim(),
                password: password,
              ),
            )
          : _auth.createUserWithEmailAndPassword(
              email: email.trim(),
              password: password,
            ),
    );
    final user = result.user;
    try {
      await user?.sendEmailVerification();
    } on FirebaseAuthException catch (error) {
      // La cuenta ya existe: el correo se puede reenviar desde el aviso.
      debugPrint('No se envió la verificación: ${error.code}');
    }
    return _remember(user);
  }

  @override
  Future<AppUser> signInWithGoogle() async {
    if (kIsWeb) {
      final provider = GoogleAuthProvider();
      final guest = _guest;
      return _linkOrSignIn(
        link: guest == null ? null : () => guest.linkWithPopup(provider),
        signIn: () => _auth.signInWithPopup(provider),
      );
    }
    final source = google;
    if (source == null) {
      throw const AuthFailure('Falta GOOGLE_SERVER_CLIENT_ID en .env');
    }
    final credential = GoogleAuthProvider.credential(
      idToken: await source.idToken(),
    );
    final guest = _guest;
    return _linkOrSignIn(
      link: guest == null ? null : () => guest.linkWithCredential(credential),
      signIn: () => _auth.signInWithCredential(credential),
    );
  }

  @override
  Future<void> sendPasswordReset({String? email}) async {
    final target = email ?? _auth.currentUser?.email;
    if (target == null || target.isEmpty) {
      throw const ValidationFailure('La cuenta no tiene correo');
    }
    await _guard(() => _auth.sendPasswordResetEmail(email: target));
  }

  @override
  Future<void> sendEmailVerification() async {
    final user = _auth.currentUser;
    if (user == null || user.isAnonymous) {
      throw const AccountRequiredFailure();
    }
    await _guard(user.sendEmailVerification);
  }

  @override
  Future<AppUser> refreshUser() async {
    final user = _auth.currentUser;
    if (user == null) return currentUser;
    await _guard(user.reload);
    // Token nuevo: el claim `email_verified` que lee la API cambia con él.
    await _guard(() => _auth.currentUser!.getIdToken(true));
    final refreshed = _remember(_auth.currentUser);
    _users.add(refreshed);
    return refreshed;
  }

  @override
  Future<void> signOut() async {
    try {
      await google?.signOut();
    } on Object catch (error) {
      debugPrint('Google no cerró su sesión: $error');
    }
    await _guard(_auth.signOut);
  }

  @override
  bool get hasSeenWelcome => _preferences.getBool(_welcomeKey) ?? false;

  @override
  Future<void> markWelcomeSeen() => _preferences.setBool(_welcomeKey, true);

  Future<void> dispose() async {
    await _subscription.cancel();
    await _changes.close();
    await _users.close();
  }

  /// El invitado de la sesión abierta, o `null` si no es un invitado.
  User? get _guest {
    final user = _auth.currentUser;
    return user != null && user.isAnonymous ? user : null;
  }

  /// Vincula al invitado si hay uno; si esa cuenta de Google ya existía, entra
  /// en ella sin vincular.
  Future<AppUser> _linkOrSignIn({
    required Future<UserCredential> Function()? link,
    required Future<UserCredential> Function() signIn,
  }) async {
    if (link != null) {
      try {
        final linked = await link();
        final user = _remember(linked.user);
        _users.add(user);
        return user;
      } on FirebaseAuthException catch (error) {
        if (error.code != 'credential-already-in-use' &&
            error.code != 'email-already-in-use') {
          throw _toFailure(error);
        }
        final existing = error.credential;
        final result = await _guard(
          existing == null
              ? signIn
              : () => _auth.signInWithCredential(existing),
        );
        return _remember(result.user);
      }
    }
    return _remember((await _guard(signIn)).user);
  }

  AppUser _remember(User? user) {
    if (user == null) throw const ServerFailure('Firebase no devolvió usuario');
    return _lastUser = _toAppUser(user);
  }

  static AppUser _toAppUser(User user) {
    final providers = {for (final info in user.providerData) info.providerId};
    return AppUser(
      uid: user.uid,
      // Nunca el nombre de Google ni el correo (regla 7): el apodo llega de
      // `users/{uid}` y la app lo pone encima de este.
      alias: user.isAnonymous ? guestAlias : accountAlias,
      isGuest: user.isAnonymous,
      isEmailVerified: !user.isAnonymous && user.emailVerified,
      hasPassword: providers.contains(EmailAuthProvider.PROVIDER_ID),
      photoUrl: providers.contains(GoogleAuthProvider.PROVIDER_ID)
          ? user.photoURL
          : null,
    );
  }

  /// Convierte los errores del SDK en un `Failure` (CLAUDE.md, regla 10).
  static Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on FirebaseAuthException catch (error) {
      throw _toFailure(error);
    }
  }

  static Failure _toFailure(FirebaseAuthException error) {
    // La pantalla muestra un mensaje amable; el código queda en la consola.
    debugPrint('FirebaseAuth falló: ${error.code} · ${error.message}');
    return switch (error.code) {
      'network-request-failed' => NetworkFailure(error.code),
      'email-already-in-use' ||
      'credential-already-in-use' ||
      'account-exists-with-different-credential' => AccountExistsFailure(
        error.code,
      ),
      'invalid-email' || 'weak-password' => ValidationFailure(error.code),
      'popup-closed-by-user' ||
      'cancelled-popup-request' => CancelledFailure(error.code),
      'invalid-credential' ||
      'wrong-password' ||
      'user-not-found' ||
      'user-disabled' ||
      'too-many-requests' => AuthFailure(error.code),
      _ => ServerFailure(error.code),
    };
  }
}
